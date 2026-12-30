# frozen_string_literal: true

require_relative 'entities'
require_relative 'corporation'
require_relative 'map'
require_relative 'meta'
require_relative '../base'

module Engine
  module Game
    module G18HN
      class Game < Game::Base
        include_meta(G18HN::Meta)
        include G18HN::Entities
        include G18HN::Map

        GAME_END_CHECK = { bankrupt: :immediate, bank: :full_or }.freeze

        CURRENCY_FORMAT_STR = '%sM'

        BANK_CASH = 12_000
        STARTING_CASH = { 3 => 800, 4 => 600, 5 => 500 }.freeze
        # 9. Varianten: the optional eighth private adds 10M to every player
        SEIDLER_EXTRA_CASH = 10

        SELL_AFTER = :first

        SELL_MOVEMENT = :down_block

        SELL_BUY_ORDER = :sell_buy

        CERT_LIMIT = { 3 => 28, 4 => 21, 5 => 17 }.freeze

        HOME_TOKEN_TIMING = :operate

        # 8.4.2: no track may lead into the closed sides of Wetzlar
        IMPASSABLE_HEX_COLORS = %i[blue gray red brown].freeze

        # 8.4.2: an upgrade needs only a reachable hex, not new connected track
        TRACK_RESTRICTION = :permissive

        # ch. 6: every bid is a multiple of 5
        MUST_BID_INCREMENT_MULTIPLE = true

        RIGHT_COST = 40

        # node walks an obligation search may take from each start before it waits for the next build
        OBLIGATION_WALK_LIMIT = 20_000

        MUST_BUY_TRAIN = :always

        # 8.4.7: free choice of train and negotiated price in an emergency buy
        EBUY_DEPOT_TRAIN_MUST_BE_CHEAPEST = false
        EBUY_FROM_OTHERS = :always

        CORPORATION_CLASS = G18HN::Corporation

        CORPORATIONS_OPERATING_RIGHTS = {
          'FWN' => 'KAS',
          'FHB' => 'KAS',
          'LTB' => 'NAS',
          'WEG' => 'NAS',
          'MWB' => 'KAS',
          'WLB' => 'WAL',
          'SB' => 'DAR',
          'HLB' => 'DAR',
          'MNB' => 'DAR',
          'VB' => 'DAR',
        }.freeze

        CONCESSION_REGIONS = { 'WC' => 'WAL', 'HKC' => 'KAS', 'NC' => 'NAS', 'HDC' => 'DAR' }.freeze

        CONCESSIONS = %w[WC HKC NC HDC FC].freeze

        # transit bonus: each region pays its own row's value for the other region's direction
        TRANSIT_REGIONS = {
          'Pfalz' => { dir: :S, S: 10, N: 40, O: 30, W: 20 },
          'Baden' => { dir: :S, S: 10, N: 40, O: 20, W: 30 },
          'Hannover' => { dir: :N, S: 40, N: 20, O: 20, W: 20 },
          'Ostwestfalen' => { dir: :N, S: 40, N: 10, O: 30, W: 10 },
          'Südwestfalen' => { dir: :W, S: 20, N: 20, O: 20, W: 20 },
          'Rheinland' => { dir: :W, S: 10, N: 60, O: 40, W: 20 },
          'Thüringen' => { dir: :O, S: 30, N: 10, O: 20, W: 30 },
          'Franken' => { dir: :O, S: 10, N: 40, O: 30, W: 20 },
        }.freeze

        FRANKFURT_HEXES = %w[J11 J13].freeze

        TOKEN_BLOCKED_HEXES = %w[J11 J13 G10].freeze

        # 8.4.2: the six bridge positions over the Rhine and the Main estuary, each side as [hex, edge]
        BRIDGES = [
          [['K8', 3], ['J9', 0]],
          [['K8', 5], ['L9', 2]],
          [['K8', 4], ['K10', 1]],
          [['J9', 5], ['K10', 2]],
          [['N9', 4], ['N11', 1]],
          [['J5', 0], ['K4', 3]],
        ].freeze
        BRIDGE_COST = 60

        NATIONAL_REGION_HEXES = {
          'KAS' => %w[A4 A18 B17 C16 C18 C20 D17 D19 D21 E14 E16 E18 E20 F13 F15 F19 F21 G20 H19 I16 I18 J15],
          'WAL' => %w[A2 B15 C12 C14 D13 D15 E12],
          'DAR' => %w[A8 F11 F17 G12 G14 G16 G18 H11 H13 H15 H17 I12 I14 K4 K6 K8 K10 K12 K14 L5 L7 L9 L11 L13 M6 M8 M10 M12 N7 N9
                      N11 N13 O12],
          'NAS' => %w[A6 F5 F7 F9 G4 G6 G8 H3 H5 H7 H9 I4 I6 I8 J5 J7 J9],
          'ALL' => %w[B11 B19 E10 E22 F23 G22 G2 G10 H1 I2 I10 J3 J11 J13 K16 N5 O6 O8 O10],
        }.deep_freeze

        MARKET = [
          ['', '', '85', '90', '100p', '110', '120', '130', '140', '160', '180', '200', '225', '250', '275', '300', '325', '350',
           '375', '400'],
          ['', '75', '80', '85', '90p', '100', '110', '120', '130', '140', '160', '180', '200', '225', '250', '275', '300', '325',
           '350', '375'],
          %w[65 70 75 80 85p 90 100 110 120 130 140 160 180 200 225 250 275 300],
          %w[60 65 70 75 80p 85 90 100 110 120 130 140 160 180 200],
          %w[55 60 65 70 75p 80 85 90 100 110 120 130],
          %w[50 55 60 65 70p 75 80 85 90 100],
          %w[45 50 55 60 65 70 75 80],
          %w[40 45 50 55 60 65],
        ].freeze

        PHASES = [
          {
            name: '2',
            train_limit: 4,
            tiles: [:yellow],
            operating_rounds: 1,
          },
          {
            name: '3',
            on: '3',
            train_limit: 4,
            tiles: %i[yellow green],
            operating_rounds: 2,
            status: ['may_exchange'],
          },
          {
            name: '4',
            on: '4',
            train_limit: 3,
            tiles: %i[yellow green],
            operating_rounds: 2,
            status: ['may_exchange'],
          },
          {
            name: '5',
            on: '5',
            train_limit: 2,
            tiles: %i[yellow green brown],
            operating_rounds: 3,
            status: %w[borders_gone frankfurt_open],
          },
          {
            name: '6',
            on: '6',
            train_limit: 2,
            tiles: %i[yellow green brown],
            operating_rounds: 3,
            status: %w[borders_gone frankfurt_open],
          },
        ].freeze

        STATUS_TEXT = Base::STATUS_TEXT.dup.merge(
          'may_exchange' => ['Exchange', 'BE, FB, TB and OB may be exchanged for a share before each SR and OR'],
          'borders_gone' => ['No borders', 'Concessions no longer apply, only the Frankfurt transit right is still needed'],
          'frankfurt_open' => ['Frankfurt open', 'Every company may lay track in Frankfurt'],
        ).freeze

        TRAINS = [
          {
            name: '2',
            distance: 2,
            price: 80,
            rusts_on: '4',
            num: 9,
            variants: [
              {
                name: '2+2',
                distance: [{ 'nodes' => ['town'], 'pay' => 2, 'visit' => 2 },
                           { 'nodes' => %w[city offboard town], 'pay' => 2, 'visit' => 2 }],
                price: 100,
              },
            ],
          },
          {
            name: '3',
            distance: 3,
            price: 150,
            rusts_on: '6',
            num: 6,
            variants: [
              {
                name: '3+3',
                distance: [{ 'nodes' => ['town'], 'pay' => 3, 'visit' => 3 },
                           { 'nodes' => %w[city offboard town], 'pay' => 3, 'visit' => 3 }],
                price: 180,
              },
            ],
          },
          {
            name: '4',
            distance: 4,
            price: 320,
            num: 5,
            variants: [
              {
                name: '4+4',
                distance: [{ 'nodes' => ['town'], 'pay' => 4, 'visit' => 4 },
                           { 'nodes' => %w[city offboard town], 'pay' => 4, 'visit' => 4 }],
                price: 400,
              },
            ],
          },
          {
            name: '5',
            distance: 5,
            price: 450,
            num: 4,
            events: [{ 'type' => 'close_companies' }],
            variants: [
              {
                name: '5+5',
                distance: [{ 'nodes' => ['town'], 'pay' => 5, 'visit' => 5 },
                           { 'nodes' => %w[city offboard town], 'pay' => 5, 'visit' => 5 }],
                price: 550,
              },
            ],
          },
          {
            name: '6',
            distance: 6,
            price: 600,
            num: 11,
            variants: [
              {
                name: '6+6',
                distance: [{ 'nodes' => ['town'], 'pay' => 6, 'visit' => 6 },
                           { 'nodes' => %w[city offboard town], 'pay' => 6, 'visit' => 6 }],
                price: 720,
              },
            ],
          },
        ].freeze
        def corporation_show_individual_reserved_shares?
          false
        end

        def concession_companies
          @concession_companies ||= self.class::CONCESSIONS.to_h { |id| [id, company_by_id(id)] }
        end

        def seidler_variant?
          @seidler_variant ||= @optional_rules&.include?(:Seidler)
        end

        def waterfall_auction?
          @optional_rules.include?(:waterfall_auction)
        end

        def initial_auction_companies
          @companies.select { |company| company.meta[:start_packet] }
        end

        def init_companies(_players)
          companies = super
          companies.reject! { |c| c.sym == 'SS' } unless seidler_variant?
          companies
        end

        def granted_right?(corporation, concession_id)
          @granted_rights[corporation.id].include?(concession_id)
        end

        def buy_right(entity, concession_id)
          concession = concession_companies[concession_id]
          seller = concession.owner
          entity.spend(RIGHT_COST, seller)
          grant_right!(entity, concession)
          @log << "#{entity.name} buys the #{concession.name} from #{seller.name} for #{format_currency(RIGHT_COST)}"
          # 8.4.3: a route through another country counts once the concession is bought
          check_obligations!
        end

        def grant_right!(corporation, concession_company)
          @granted_rights[corporation.id] << concession_company.id
          clear_graph_for_entity(corporation)
          update_rights_abilities!(corporation)
        end

        def can_buy_right?(entity, concession_id)
          return false unless entity.corporation?
          return false if granted_right?(entity, concession_id)

          concession = company_by_id(concession_id)
          return false if concession.nil? || concession.closed? || concession.owner.nil?

          region = self.class::CONCESSION_REGIONS[concession_id]
          return false if region && operating_rights(entity).include?(region)

          buying_power(entity) >= RIGHT_COST
        end

        def init_starting_cash(players, bank)
          return super unless seidler_variant?

          cash = self.class::STARTING_CASH[players.size] + self.class::SEIDLER_EXTRA_CASH
          players.each do |player|
            bank.spend(cash, player)
          end
        end

        def setup_preround
          # Make sure the start player order is randomized
          @players.sort_by! { rand }
        end

        def setup
          super
          @granted_rights = Hash.new { |h, k| h[k] = Set.new }
          @obligations_met = Set.new
          @built_bridges = []
          @bridge_or = {}
          @bridge_paths = []
          @founded_in_brown = Set.new
          # 5.3 / 8.4.4: FHB's second free station waits for Hanau, whose slot stays reserved until then
          fhb = corporation_by_id('FHB')
          fhb.tokens << Engine::Token.new(fhb, type: :hanau)
          hex_by_id(self.class::HANAU_HEX).tile.add_reservation!(fhb, 0)
          @rights_abilities = {}
          @corporations.each { |corporation| update_rights_abilities!(corporation) }
        end

        # ch. 6: nobody opened a private other than HB, so the privates earn once before the auction goes on
        def pause_auction!
          @auction_paused = true
        end

        def auction_paused?
          @auction_paused
        end

        def short_operating_round
          @log << '-- Short operating round during the initial auction --'
          G18HN::Round::Operating.new(self, [G18HN::Step::FrankfurtTrack], round_num: @round.round_num)
        end

        # ch. 6: the short OR of the initial auction must not read like a regular OR
        def round_description(name, round_number = nil)
          return super if name != self.class::OPERATING_ROUND_NAME || !auction_paused?

          'Short Operating Round (initial auction)'
        end

        def new_auction_round
          Engine::Round::Auction.new(self, [
            waterfall_auction? ? G18HN::Step::WaterfallAuction : G18HN::Step::SingleItemAuction,
          ])
        end

        def resume_auction_round!
          @paused_auction_round.steps.each(&:unpass!)
          @paused_auction_round
        end

        def priority_deal_player
          last_buyer = @paused_auction_round.last_to_act if auction_paused?
          return super unless last_buyer

          @players[(@players.index(last_buyer) + 1) % @players.size]
        end

        def store_player_info
          super unless auction_paused?
        end

        def next_sr_player_order
          if @round.is_a?(Engine::Round::Auction) || auction_paused?
            return waterfall_auction? ? :after_last_to_act : :least_cash
          end
          return :most_cash if @optional_rules&.include?(:cash_order)

          super
        end

        def next_sr_position(entity)
          return super unless auction_paused?

          players = @players.reject(&:bankrupt)
          players.sort_by { |player| [player.cash, @players.index(player)] }.index(entity)
        end

        def next_round!
          @round =
            case @round
            when Engine::Round::Stock
              @operating_rounds = @phase.operating_rounds
              reorder_players
              new_exchange_round(Engine::Round::Operating)
            when G18HN::Round::Exchange
              if @round_after_exchange == Engine::Round::Stock
                new_stock_round
              else
                new_operating_round(@round.round_num)
              end
            when Engine::Round::Operating
              if auction_paused?
                @auction_paused = false
                waterfall_auction? ? resume_auction_round! : new_auction_round
              elsif @round.round_num < @operating_rounds
                or_round_finished
                new_exchange_round(Engine::Round::Operating, @round.round_num + 1)
              else
                @turn += 1
                or_round_finished
                or_set_finished
                new_exchange_round(Engine::Round::Stock)
              end
            when Engine::Round::Auction
              if auction_paused?
                @paused_auction_round = @round
                short_operating_round
              else
                init_round_finished
                reorder_players
                new_stock_round
              end
            end
        end

        def stock_round
          Engine::Round::Stock.new(self, [
            Engine::Step::DiscardTrain,
            G18HN::Step::BuySellParShares,
          ])
        end

        def operating_round(round_num)
          G18HN::Round::Operating.new(self, [
            Engine::Step::Bankrupt,
            G18HN::Step::FrankfurtTrack,
            G18HN::Step::ExchangeTrack,
            G18HN::Step::SpecialBuy,
            G18HN::Step::SpecialTrack,
            Engine::Step::HomeToken,
            G18HN::Step::Track,
            G18HN::Step::Token,
            G18HN::Step::Route,
            G18HN::Step::Dividend,
            Engine::Step::DiscardTrain,
            G18HN::Step::BuyTrain,
          ], round_num: round_num)
        end

        # 8.1: in the green phase the owners of BE, FB, TB and OB may exchange between rounds
        def new_exchange_round(next_round, round_num = 1)
          @round_after_exchange = next_round
          exchange_round(round_num)
        end

        def exchange_round(round_num)
          G18HN::Round::Exchange.new(self, [
            G18HN::Step::Exchange,
            G18HN::Step::ExchangeTrack,
          ], round_num: round_num)
        end

        def exchange_order
          @companies.select { |company| !company.closed? && abilities(company, :exchange, time: 'any') }
        end

        def exchange_share(company)
          return unless (ability = abilities(company, :exchange, time: 'any'))

          exchange_corporations(ability).first.reserved_shares.first
        end

        def exchange_private!(company)
          share = exchange_share(company)
          @share_pool.buy_shares(company.owner, share.to_bundle, exchange: company)
          # 7.1: an exchanged reserved share is ordinary stock and must be buyable from the pool
          share.buyable = true
          # 5.3: FB gives FHB its second home station in Hanau
          place_hanau_token! if abilities(company, :token, time: 'exchange')
        end

        def place_hanau_token!
          fhb = corporation_by_id('FHB')
          hex = hex_by_id(self.class::HANAU_HEX)
          hex.tile.cities.first.place_token(fhb, fhb.find_token_by_type(:hanau), free: true, check_tokenable: false)
          clear_graph_for_entity(fhb)
          @log << "#{fhb.name} places its second home station on #{hex.name}"
        end

        def or_round_finished
          forced_exchanges!
        end

        # 5.3 / 8.5: BE, TB and OB are exchanged at the end of the OR in which others built all their hexes
        def forced_exchanges!
          exchange_order.each do |company|
            next unless special_hexes_built?(company)

            @log << "#{company.name} must be exchanged"
            exchange_private!(company)
            company.close!
          end
          check_bank_broken!
        end

        # 5.3 / 8.1: at the start of brown the remaining exchange privates are exchanged, unpaid this OR
        def event_close_companies!
          exchange_order.each do |company|
            share = exchange_share(company)
            @log << "#{company.name} must be exchanged"
            exchange_private!(company)
            @round.non_paying_shares << share
            # BE, TB and OB stay open for their special tile, see close: never in entities.rb
            if special_hexes_built?(company)
              company.close!
            elsif abilities(company, :tile_lay, time: 'exchange')
              @round.exchanged_companies << company
            end
          end
          # 5.3: HB may lay its brown tile now and closes afterwards
          @companies.each do |company|
            next if company.closed? || @round.exchanged_companies.include?(company)

            # time: 'exchange' also matches when: 'any', so check the timing itself
            @round.exchanged_companies << company if abilities(company, :tile_lay, time: 'exchange')&.when?('exchange')
          end
          super
        end

        # 7.1: a player may hold more than 60 percent through exchange or the open market
        def can_hold_above_corp_limit?(_entity)
          true
        end

        def special_hexes_built?(company)
          return false unless (ability = abilities(company, :tile_lay, time: 'exchange'))

          Array(ability.hexes).all? { |id| hex_by_id(id).tile.color != :white }
        end

        def after_phase_change(name)
          clear_graph
          return unless name == '5'

          # 8.4.3: from brown on (phase 5) a route through another country needs no concession
          check_obligations!
          @hexes.each { |hex| hex.tile.reframe!(nil) }
          @corporations.each { |corporation| update_rights_abilities!(corporation) }
        end

        def obligation_met?(corporation)
          @obligations_met.include?(corporation)
        end

        def founded_in_brown?(corporation)
          @founded_in_brown.include?(corporation)
        end

        # 7.3: a company founded after brown starts gets its full capital when it floats
        def after_par(corporation)
          super
          @founded_in_brown << corporation if borders_gone?
        end

        # 7.3: five times par on float, the other five once the obligation is met
        def float_corporation(corporation)
          @log << "#{corporation.name} floats"
          shares = founded_in_brown?(corporation) || obligation_met?(corporation) ? 10 : 5
          @bank.spend(corporation.par_price.price * shares, corporation)
          @log << "#{corporation.name} receives #{format_currency(corporation.cash)}"
        end

        # 8.4.3: any build can complete the obligation of any company
        def check_obligations!
          @corporations.each do |corporation|
            next if obligation_met?(corporation) || !obligation_complete?(corporation)

            @obligations_met << corporation
            @log << "#{corporation.name} completes its obligated track route"
            next if !corporation.floated? || founded_in_brown?(corporation)

            amount = corporation.par_price.price * 5
            @bank.spend(amount, corporation)
            @log << "#{corporation.name} receives #{format_currency(amount)}"
          end
        end

        def obligation_complete?(corporation)
          if (hexes = self.class::BUILT_OBLIGATIONS[corporation.id])
            return hexes.all? { |id| hex_by_id(id).tile.color != :white }
          end

          obligation = self.class::OBLIGATIONS[corporation.id]
          stops = obligation.each_with_index.map do |ids, index|
            nodes = ids.flat_map { |id| hex_by_id(id).tile.nodes }
            next nodes if index.zero? || index == obligation.size - 1

            # 8.4.4: a city full of other companies' stations stays reachable, so it only blocks a stop in between
            nodes.reject { |node| node.city? && node.blocks?(corporation) }
          end
          return false if stops.any?(&:empty?)

          skip_paths = graph_skip_paths(corporation)
          return false unless legs_connected?(stops, corporation, skip_paths)

          first, *rest = stops
          # one walk limit per start, so a dense network behind one start cannot hide the other
          first.any? { |node| route_from?(node, rest, corporation, skip_paths, {}, {}, Hash.new(0)) }
        end

        # each leg on its own, without passing the other stops; a route needs this, and it is cheap to check
        def legs_connected?(stops, corporation, skip_paths)
          (0...(stops.size - 1)).all? do |index|
            walls = (stops.take(index) + stops.drop(index + 2)).flatten.to_h { |other| [other, true] }
            track_connects?(stops[index], stops[index + 1], corporation, skip_paths, walls)
          end
        end

        # loose connectivity: ignoring gauge, lanes and reversing only adds track, never removes it
        def track_connects?(from, targets, corporation, skip_paths, walls)
          seen = {}
          queue = from.flat_map(&:paths).reject { |path| skip_paths&.key?(path) }
          until queue.empty?
            path = queue.pop
            next if seen[path]

            seen[path] = true
            return true if path.nodes.intersect?(targets)

            neighbors = track_neighbors(path, corporation, walls)
            queue.concat(neighbors.reject { |other| seen[other] || skip_paths&.key?(other) })
          end
          false
        end

        def track_neighbors(path, corporation, walls)
          neighbors = path.junction ? path.junction.paths.dup : []
          path.exits.each do |edge|
            next unless (hex = path.hex.neighbors[edge])

            neighbors.concat(hex.paths[path.hex.invert(edge)])
          end
          unless path.terminal?
            path.nodes.each do |node|
              neighbors.concat(node.paths) if !walls[node] && !node.blocks?(corporation)
            end
          end
          neighbors
        end

        # 8.4.3: one route an unlimited train could run, through the stops in printed order
        def route_from?(node, stops, corporation, skip_paths, visited, visited_paths, walks)
          return true if stops.empty?

          targets, *later = stops
          ahead = visited.merge(later.flatten.to_h { |later_node| [later_node, true] })
          # this leg starts at the stop reached last, which must not count as visited
          ahead.delete(node)
          node.walk(corporation: corporation, skip_paths: skip_paths, visited: ahead,
                    visited_paths: visited_paths.dup, walk_calls: walks) do |path, paths, nodes|
            # dense networks: give up for now, the next build checks again
            return false if walks[:all] > self.class::OBLIGATION_WALK_LIMIT

            (path.nodes & targets).each do |target|
              return true if route_from?(target, later, corporation, skip_paths, nodes.dup, paths.dup, walks)
            end
          end
          false
        end

        def national_hexes(corporation_id)
          self.class::NATIONAL_REGION_HEXES[corporation_id]
        end

        def operating_rights(entity)
          rights = Array(self.class::CORPORATIONS_OPERATING_RIGHTS[entity.id])
          rights += @granted_rights[entity.id].filter_map { |id| self.class::CONCESSION_REGIONS[id] }
          rights | ['ALL']
        end

        # 8.4.1: from the brown phase on the borders are gone and concessions are meaningless
        def borders_gone?
          @phase.status.include?('borders_gone')
        end

        # 8.4.1: hexes the entity may operate in, nil once the borders are gone
        def operating_hexes(entity)
          return nil if borders_gone?

          operating_rights(entity).flat_map { |national| national_hexes(national) }.to_set
        end

        def hex_operating_rights?(entity, hex)
          return true if borders_gone?

          nationals = operating_rights(entity)
          nationals.any? { |national| national_hexes(national).include?(hex.name) }
        end

        # 8.4.1: track in a country without a concession must not be used to reach hexes elsewhere
        def graph_skip_paths(entity)
          return nil unless entity&.corporation?

          # 8.4.5: the local line is barred without the Frankfurt right, brown shortcut or not
          frankfurt = granted_right?(entity, 'FC')
          hexes = operating_hexes(entity)
          skip_paths = {}
          @hexes.each do |hex|
            rights = hexes.nil? || hexes.include?(hex.name)
            hex.tile.paths.each do |path|
              skip_paths[path] = true if !rights || (!frankfurt && path.track == :narrow)
            end
          end
          skip_paths.empty? ? nil : skip_paths
        end

        # the base class places the home token without clearing the graph cache
        def place_home_token(corporation)
          super
          clear_graph_for_entity(corporation)
        end

        def token_blocked_hex?(hex)
          self.class::TOKEN_BLOCKED_HEXES.include?(hex.name)
        end

        # the F/W and F/E labels also bind private companies, which lay with special = true
        def upgrades_to?(from, to, special = false, selected_company: nil)
          frankfurt = self.class::FRANKFURT_HEXES.include?(from.hex&.name)
          return false if frankfurt && !upgrades_to_correct_label?(from, to)
          # special skips the base town and city count; only the Frankfurt tiles may change it
          return false if special && !frankfurt &&
                          (from.towns.size != to.towns.size || from.cities.size != to.cities.size)
          return false if regular_tile_lay?(selected_company) && !upgrades_to_correct_label?(from, to)

          without_bridge_paths(from) { super }
        end

        def regular_tile_lay?(company)
          ability = company&.all_abilities&.find { |candidate| candidate.type == :tile_lay }
          !ability.nil? && !ability.special
        end

        def bridge_name(index)
          self.class::BRIDGES[index].map { |id, _edge| hex_by_id(id).location_name }.join('-')
        end

        # 8.4.2: one bridge per OR next to a station the company reaches; the concession is not needed to build it
        def buildable_bridges(entity)
          return [] if !@round.operating? || @round.current_operator != entity
          return [] if @bridge_or[entity] == current_or

          nodes = graph_for_entity(entity).connected_nodes(entity)
          self.class::BRIDGES.each_index.select do |index|
            !@built_bridges.include?(index) &&
              self.class::BRIDGES[index].any? do |id, _edge|
                hex_by_id(id).tile.city_towns.any? { |node| nodes[node] && !(node.city? && node.blocks?(entity)) }
              end
          end
        end

        # 5.3: the owner of BR may build a bridge for free for each company it directs
        def free_bridge?(entity)
          br = company_by_id('BR')
          return false if !br || br.closed? || !br.owner&.player? || br.owner != entity.owner

          (bridge_ability(br)&.count || 0).positive?
        end

        def bridge_ability(company)
          company.all_abilities.find { |ability| ability.type == :description }
        end

        def build_bridge(entity, index, free: false)
          entity.spend(self.class::BRIDGE_COST, @bank) unless free
          @built_bridges << index
          @bridge_or[entity] = current_or
          self.class::BRIDGES[index].each do |id, edge|
            tile = hex_by_id(id).tile
            add_bridge_path!(tile, edge)
            # the bridge replaces the river border, so a later tile lay pays nothing for it
            tile.borders.reject! { |border| border.edge == edge }
          end
          clear_graph
          if free
            use_free_bridge(entity, index)
          else
            @log << "#{entity.name} builds the bridge #{bridge_name(index)} for #{format_currency(self.class::BRIDGE_COST)}"
          end
          check_obligations!
        end

        def use_free_bridge(entity, index)
          br = company_by_id('BR')
          ability = bridge_ability(br)
          ability.use!
          @log << "#{entity.name} builds the bridge #{bridge_name(index)} for free (#{br.name})"
          if ability.count.positive?
            @log << "#{br.name} is flipped"
          else
            br.close!
            @log << "#{br.name} closes"
          end
        end

        # route paths are rotated copies, so a bridge path is found by its tile and index
        def bridge_for(path)
          return unless @bridge_paths.any? { |bridge| bridge.tile == path.tile && bridge.index == path.index }

          self.class::BRIDGES.index { |sides| sides.any? { |id, edge| id == path.hex.id && path.exits.include?(edge) } }
        end

        def bridge_usable?(index)
          self.class::BRIDGES[index].all? { |id, _edge| hex_by_id(id).tile.city_towns.first.max_revenue.positive? }
        end

        def bridge_edges(hex)
          self.class::BRIDGES.flat_map { |sides| sides.select { |id, _edge| id == hex.id }.map(&:last) }
        end

        def built_bridge_edges(hex)
          @built_bridges.flat_map { |index| self.class::BRIDGES[index].select { |id, _edge| id == hex.id }.map(&:last) }
        end

        def restore_bridge_paths!(hex)
          missing = built_bridge_edges(hex).reject { |edge| hex.tile.exits.include?(edge) }
          missing.each { |edge| add_bridge_path!(hex.tile, edge) }
          clear_graph unless missing.empty?
        end

        # 8.4: a bridge belongs to track building, so a station or a run closes it for this OR
        def close_bridge_window!(entity)
          @bridge_or[entity] = current_or
        end

        def without_bridge_paths(tile)
          paths = tile.instance_variable_get(:@paths)
          bridges = paths & @bridge_paths
          return yield if bridges.empty?

          begin
            reset_tile_paths!(tile, paths - bridges)
            yield
          ensure
            reset_tile_paths!(tile, paths)
          end
        end

        # a tile going back to the supply must not keep the bridge of the hex it left
        def remove_bridge_paths!(tile)
          bridges = tile.instance_variable_get(:@paths) & @bridge_paths
          return if bridges.empty?

          reset_tile_paths!(tile, tile.instance_variable_get(:@paths) - bridges)
        end

        # the engine has no public way to add a path to a laid tile, so this sets the tile's path caches itself
        def add_bridge_path!(tile, edge)
          bridge = Engine::Part::Edge.new((edge - tile.rotation) % 6)
          path = Engine::Part::Path.make_lanes(tile.city_towns.first, bridge)
          [bridge, path].each do |part|
            part.index = tile.parts.size + bridge.num
            part.tile = tile
          end
          @bridge_paths << path
          reset_tile_paths!(tile, tile.instance_variable_get(:@paths) + [path])
        end

        def reset_tile_paths!(tile, paths)
          tile.instance_variable_set(:@paths, paths)
          tile.instance_variable_set(:@edges, paths.flat_map(&:edges).uniq)
          tile.instance_variable_set(:@nodes, paths.flat_map(&:nodes).uniq)
          tile.instance_variable_set(:@stops, paths.flat_map(&:stops).uniq)
          %i[@_paths @_paths_by_exit @_exits @_exit_count @preferred_city_town_edges].each do |var|
            tile.instance_variable_set(var, nil)
          end
          tile.city_towns.each(&:clear!)
        end

        def current_or
          "#{@turn}.#{@round.round_num}"
        end

        # in yellow and green phases only the FL private may build Frankfurt
        def frankfurt_track_blocked?(hex)
          self.class::FRANKFURT_HEXES.include?(hex.name) && !@phase.status.include?('frankfurt_open')
        end

        # 8.4.7: shares of the company buying its train may cost the director his post, but only after the buy
        def deferred_presidency?(bundle)
          @round.operating? && bundle.corporation == @round.current_operator
        end

        def sell_shares_and_change_price(bundle, allow_president_change: true, swap: nil, movement: nil)
          return super unless deferred_presidency?(bundle)

          seller = bundle.owner
          super(bundle, allow_president_change: false, swap: swap, movement: movement)
          hand_over_presidents_share!(bundle, seller) if bundle.presidents_share
        end

        # 8.4.7: the certificate changes hands with the sale, the post only after the buy
        def hand_over_presidents_share!(bundle, seller)
          return unless (president = next_president(bundle.corporation))

          @share_pool.change_president(bundle.presidents_share, @share_pool, president)
          @share_pool.handle_partial(bundle, @share_pool, seller) if bundle.partial?
        end

        def next_president(corporation)
          previous_president = corporation.owner
          max_shares = corporation.player_share_holders.values.max
          majority_share_holders = corporation.player_share_holders.select { |_, p| p == max_shares }.keys
          return if majority_share_holders.include?(previous_president)

          majority_share_holders
            .select { |p| p.percent_of(corporation) >= corporation.presidents_percent }
            .min_by { |p| @share_pool.distance(previous_president, p) }
        end

        def deferred_president_change!(corporation)
          return unless (president = next_president(corporation))

          previous_president = corporation.owner
          corporation.owner = president
          @log << "#{president.name} becomes the president of #{corporation.name}"
          presidents_share = corporation.presidents_share
          @share_pool.change_president(presidents_share, previous_president, president) if presidents_share.owner != president
        end

        # 8.4.7: a bankrupt player always finishes last
        def player_value(player)
          player.bankrupt ? 0 : super
        end

        # 8.5: a bank at exactly 0 has run out of money too
        def check_bank_broken!
          @bank.break! unless @bank.cash.positive?
        end

        def action_processed(action)
          super
          check_bank_broken!
        end

        def payout_companies(ignore: [])
          super
          check_bank_broken!
        end

        # reserved shares of unexchanged privates are ignored
        def sold_out?(corporation)
          corporation.player_share_holders.values.sum == 100 - corporation.reserved_shares.sum(&:percent)
        end

        # 7.2: only shares of corporations that are in operation may be sold
        def check_sale_timing?(_entity, bundle)
          bundle.corporation.floated? && super
        end

        # 7.2: shares of an unfloated corporation are worth nothing, one that never operated counts one step below
        def liquidity(player, emergency: false)
          return super if emergency
          return player.cash unless sellable_turn?

          player.shares_by_corporation.sum(player.cash) do |corporation, shares|
            next 0 if shares.empty? || !corporation.floated?

            bundles = bundles_for_corporation(player, corporation)
            unless corporation.operated?
              price = @stock_market.find_share_price(corporation, :down).price
              bundles.each { |bundle| bundle.share_price = price }
            end
            bundles.select { |b| can_dump?(player, b) && @share_pool&.fit_in_bank?(b) }.max_by(&:price)&.price || 0
          end
        end

        # 7.2: a corporation that has never operated drops one step before the seller is paid
        def sellable_bundles(player, corporation)
          return super if corporation.operated? || !corporation.ipoed
          return [] unless @round.active_step.respond_to?(:can_sell?)

          # price first, then filter: the emergency step decides against the price
          bundles = bundles_for_corporation(player, corporation)
          price = @stock_market.find_share_price(corporation, :down).price
          bundles.each { |bundle| bundle.share_price = price }
          bundles.select { |bundle| @round.active_step.can_sell?(player, bundle) }
        end

        def num_certs(entity)
          super - entity.companies.count { |company| self.class::CONCESSIONS.include?(company.id) }
        end

        # 8.4.1: operating rights cover every hex a route runs through, stop or not
        def check_other(route)
          entity = route.corporation
          # 8.4.5: a bridge carries trains only once both of its ends have a station value
          route.paths.each do |path|
            next if !(index = bridge_for(path)) || bridge_usable?(index)

            raise GameError, "The bridge #{bridge_name(index)} needs a station value at both ends"
          end
          # 8.4.5: the local line between both Frankfurt stations needs the Frankfurt transit right
          if !granted_right?(entity, 'FC') && route.paths.any? { |path| path.track == :narrow }
            # no longer route over the local line becomes valid, so the auto router may give up on it
            raise RouteTooLong, "#{entity.name} needs the Frankfurt transit right to use the local line"
          end

          missing = route.all_hexes.reject { |hex| hex_operating_rights?(entity, hex) }
          return if missing.empty?

          raise GameError, "#{entity.name} needs operating rights for #{missing.map(&:name).sort.join(', ')}"
        end

        # 8.4.5: with the local line Frankfurt is one station for the train and pays its higher value
        def visited_stops(route)
          stops = super
          return stops if route.paths.none? { |path| path.track == :narrow }

          frankfurt = stops.select { |stop| self.class::FRANKFURT_HEXES.include?(stop.hex.id) }
          return stops if frankfurt.size < 2

          stops - [frankfurt.reverse.min_by { |stop| stop.route_revenue(route.phase, route.train) }]
        end

        def revenue_for(route, stops)
          super + connection_bonus(route)
        end

        def revenue_str(route)
          str = super
          bonus = connection_bonus(route)
          str += " + Transit(#{bonus})" if bonus.positive?
          str
        end

        def connection_bonus(route)
          regions = route.visited_stops.filter_map { |stop| stop.tile.location_name }
            .uniq.select { |name| self.class::TRANSIT_REGIONS.key?(name) }
          return 0 if regions.size < 2

          regions.combination(2).sum { |a, b| transit_bonus(a, b) }
        end

        def transit_bonus(region_a, region_b)
          a = self.class::TRANSIT_REGIONS[region_a]
          b = self.class::TRANSIT_REGIONS[region_b]
          a[b[:dir]] + b[a[:dir]]
        end

        def status_array(corporation)
          status = obligation_status(corporation)
          status ? [status] : nil
        end

        private

        def obligation_status(corporation)
          return if founded_in_brown?(corporation) || (borders_gone? && !corporation.ipoed)
          return 'Obligation: fulfilled' if obligation_met?(corporation)

          if (hexes = self.class::BUILT_OBLIGATIONS[corporation.id])
            return "Obligation: build Odenwald (#{hexes.map { |id| hex_location_name(id) }.join(', ')})"
          end

          stops = self.class::OBLIGATIONS[corporation.id].map { |ids| stop_name(ids) }
          "Obligation: #{stops.join(' → ')}"
        end

        def stop_name(hex_ids)
          names = hex_ids.map { |id| hex_location_name(id) }.uniq
          return names.first if names.one?

          prefixes = names.map { |name| name.split('/').first }.uniq
          prefixes.one? ? prefixes.first : names.join('/')
        end

        def hex_location_name(hex_id)
          location_name(hex_id) || hex_id
        end

        def update_rights_abilities!(corporation)
          Array(@rights_abilities[corporation]).each { |ability| corporation.remove_ability(ability) }
          @rights_abilities[corporation] = rights_descriptions(corporation).map do |description|
            ability = Ability::Base.new(type: 'base', description: description)
            corporation.add_ability(ability)
            ability
          end
        end

        def rights_descriptions(corporation)
          return granted_right?(corporation, 'FC') ? [concession_companies['FC'].name] : [] if borders_gone?

          bought = self.class::CONCESSIONS.select { |id| granted_right?(corporation, id) }
          home = operating_rights(corporation) - ['ALL'] - bought.filter_map { |id| self.class::CONCESSION_REGIONS[id] }
          home.map { |region| "#{concession_companies[self.class::CONCESSION_REGIONS.key(region)].name} (home)" } +
            bought.map { |id| concession_companies[id].name }
        end
      end
    end
  end
end
