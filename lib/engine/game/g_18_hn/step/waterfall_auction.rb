# frozen_string_literal: true

require_relative '../../../step/waterfall_auction'

module Engine
  module Game
    module G18HN
      module Step
        class WaterfallAuction < Engine::Step::WaterfallAuction
          protected

          def all_passed!
            return super if @companies.include?(@cheapest)

            @log << "Nobody buys #{@companies.first.name}, the auction pauses for a short operating round"
            @game.pause_auction!
            entities.each(&:unpass!)
            pass!
          end
        end
      end
    end
  end
end
