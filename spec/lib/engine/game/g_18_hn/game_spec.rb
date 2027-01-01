# frozen_string_literal: true

require 'spec_helper'
require_relative 'spec_helpers'

module Engine
  module Game
    module G18HN
      describe Game do
        include G18HNSpecHelpers

        let(:game) { build_game }

        # Finds a train by name among the upcoming trains of a fresh depot.
        def depot_train(name)
          game.depot.upcoming.find { |train| train.name == name }
        end

        context 'setup' do
          it 'deals the starting cash for each player count' do
            expect(build_game(players: 3).players.map(&:cash)).to eq([800] * 3)
            expect(build_game(players: 4).players.map(&:cash)).to eq([600] * 4)
            expect(build_game(players: 5).players.map(&:cash)).to eq([500] * 5)
          end

          it 'leaves the bank at 9600 after paying out three players' do
            expect(game.bank.cash).to eq(9_600)
          end

          it 'sets the certificate limit for each player count' do
            expect(build_game(players: 3).cert_limit).to eq(28)
            expect(build_game(players: 4).cert_limit).to eq(21)
            expect(build_game(players: 5).cert_limit).to eq(17)
          end

          it 'drops Seidler & Siebrecht from the company list by default' do
            expect(game.companies.size).to eq(12)
            expect(game.initial_auction_companies.map(&:id)).to eq(%w[HB BR FL BE FB TB OB])
          end

          it 'adds Seidler & Siebrecht and 10M per player with the optional rule' do
            seidler = ->(players) { build_game(players: players, optional_rules: [:Seidler]) }

            expect(seidler[3].companies.size).to eq(13)
            expect(seidler[3].initial_auction_companies.map(&:id)).to eq(%w[HB SS BR FL BE FB TB OB])
            expect(seidler[3].players.map(&:cash)).to eq([810] * 3)
            expect(seidler[4].players.map(&:cash)).to eq([610] * 4)
            expect(seidler[5].players.map(&:cash)).to eq([510] * 5)
          end

          it 'derives the same player order from the same game id' do
            first = Engine::Game::G18HN::Game.new(%w[a b c], id: 42)
            second = Engine::Game::G18HN::Game.new(%w[a b c], id: 42)

            expect(second.players.map(&:name)).to eq(first.players.map(&:name))
          end
        end

        context 'phases' do
          it 'runs five phases with their operating rounds and train limits' do
            corporation = game.corporations.first
            seen = []

            loop do
              seen << [game.phase.name, game.phase.operating_rounds, game.phase.train_limit(corporation)]
              break unless game.phase.upcoming

              game.phase.next!
            end

            expect(seen).to eq([['2', 1, 4], ['3', 2, 4], ['4', 2, 3], ['5', 3, 2], ['6', 3, 2]])
          end

          it 'shows the effects of each phase as its status' do
            seen = {}
            loop do
              seen[game.phase.name] = game.phase.status
              break unless game.phase.upcoming

              game.phase.next!
            end

            expect(seen).to eq(
              '2' => [],
              '3' => ['may_exchange'],
              '4' => ['may_exchange'],
              '5' => %w[borders_gone frankfurt_open],
              '6' => %w[borders_gone frankfurt_open],
            )
          end

          it 'explains every phase status' do
            statuses = described_class::PHASES.flat_map { |phase| phase[:status] || [] }.uniq
            expect(statuses).to contain_exactly('may_exchange', 'borders_gone', 'frankfurt_open')
            expect(described_class::STATUS_TEXT.keys).to include(*statuses)
          end
        end

        context 'trains' do
          it 'rusts the 2 in phase 4 and the 3 in phase 6' do
            expect(depot_train('2').rusts_on).to eq('4')
            expect(depot_train('3').rusts_on).to eq('6')
            expect(%w[4 5 6].map { |name| depot_train(name).rusts_on }).to all(be_nil)
          end

          it 'closes the companies on the 5 and nowhere else' do
            carriers = game.depot.upcoming.select { |train| train.events.any? { |e| e['type'] == 'close_companies' } }

            expect(carriers.map(&:name)).to eq(['5'])
          end

          it 'stocks the depot with the printed counts and plus variants' do
            expect(game.depot.upcoming.group_by(&:name).transform_values(&:size))
              .to eq('2' => 9, '3' => 6, '4' => 5, '5' => 4, '6' => 11)

            { '2' => 100, '3' => 180, '4' => 400, '5' => 550, '6' => 720 }.each do |name, price|
              variant = depot_train(name).variants["#{name}+#{name}"]

              expect(variant).not_to be_nil, "#{name} is missing its plus variant"
              expect(variant[:price]).to eq(price)
            end
          end
        end

        context 'operating rights across the phases' do
          it 'keeps WLB out of Hessen-Kassel until the borders are gone' do
            wlb = game.corporation_by_id('WLB')
            hex = game.hex_by_id('C16')

            expect(game.phase.name).to eq('2')
            expect(game.hex_operating_rights?(wlb, hex)).to be(false)
            expect(game.borders_gone?).to be(false)

            %w[3 4].each do |phase|
              advance_to_phase(game, phase)
              expect(game.hex_operating_rights?(wlb, hex)).to be(false), phase
              expect(game.borders_gone?).to be(false), phase
            end

            advance_to_phase(game, '5')

            expect(game.hex_operating_rights?(wlb, hex)).to be(true)
            expect(game.borders_gone?).to be(true)
          end
        end

        context 'track steps' do
          # Opal inserts a module included twice a second time, so the tracker must come only from the host step
          it 'leaves the engine tracker to the host steps' do
            expect(G18HN::Tracker.include?(Engine::Step::Tracker)).to be(false)

            [G18HN::Step::FrankfurtTrack, G18HN::Step::ExchangeTrack, G18HN::Step::Track].each do |step|
              expect(step.ancestors.count(Engine::Step::Tracker)).to eq(1), step.name
            end
          end

          it 'keeps the engine special track before the engine tracker' do
            [G18HN::Step::FrankfurtTrack, G18HN::Step::ExchangeTrack, G18HN::Step::SpecialTrack].each do |step|
              ancestors = step.ancestors
              expect(ancestors.index(Engine::Step::SpecialTrack)).to be < ancestors.index(Engine::Step::Tracker), step.name
            end
          end
        end

        context '990019' do
          # Player 3 holds 21 of 21 certificates in stock round 8
          let(:game) { fixture_at_action(416) }
          let(:player) { game.player_by_id(3) }
          let(:step) { game.round.active_step }
          let(:ipo_shares) do
            game.corporations.select(&:floated?).flat_map { |c| c.shares.select { |s| s.buyable && !s.president } }
          end

          it 'offers no share from the IPO to a player at the certificate limit' do
            expect(game.current_entity).to eq(player)
            expect(game.num_certs(player)).to eq(game.cert_limit(player))
            expect(step.actions(player)).to eq(%w[sell_shares pass])
            expect(ipo_shares).not_to be_empty
            expect(ipo_shares.none? { |share| step.can_buy?(player, share.to_bundle) }).to be(true)
          end

          it 'offers the IPO shares again with one more certificate allowed' do
            allow(game).to receive(:cert_limit).and_return(22)
            expect(step.actions(player)).to include('buy_shares')
          end
        end

        context 'stock market' do
          let(:market) { game.stock_market }
          let(:sb) { game.corporation_by_id('SB') }
          let(:mnb) { game.corporation_by_id('MNB') }

          it 'moves down at the start of a row when moving left' do
            game.par_corporation(sb, market.share_price([1, 1]))
            expect(sb.share_price.price).to eq(75)
            market.move_left(sb)
            expect(sb.share_price.coordinates).to eq([2, 1])
            expect(sb.share_price.price).to eq(70)

            game.par_corporation(mnb, market.share_price([7, 0]))
            expect(mnb.share_price.price).to eq(40)
            market.move_left(mnb)
            expect(mnb.share_price.coordinates).to eq([7, 0])
            expect(mnb.share_price.price).to eq(40)
          end

          it 'moves up at the end of a row when moving right' do
            game.par_corporation(sb, market.share_price([2, 17]))
            expect(sb.share_price.price).to eq(300)
            market.move_right(sb)
            expect(sb.share_price.coordinates).to eq([1, 17])
            expect(sb.share_price.price).to eq(325)

            game.par_corporation(mnb, market.share_price([0, 19]))
            expect(mnb.share_price.price).to eq(400)
            market.move_right(mnb)
            expect(mnb.share_price.coordinates).to eq([0, 19])
            expect(mnb.share_price.price).to eq(400)
          end

          it 'stays put when moving up with no box above' do
            game.par_corporation(sb, market.share_price([1, 1]))
            expect(sb.share_price.price).to eq(75)
            market.move_up(sb)
            expect(sb.share_price.coordinates).to eq([1, 1])
            expect(sb.share_price.price).to eq(75)
          end
        end
      end
    end
  end
end
