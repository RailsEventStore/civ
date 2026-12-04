module ReadModel
  class GameReadModel < ApplicationRecord
    self.table_name = "read_model_games"

    serialize :current_turn, coder: YamlInJsonb
    serialize :unfinished_player_ids, coder: YamlInJsonb
    serialize :registered_slots, coder: YamlInJsonb
    serialize :player_ids, coder: YamlInJsonb

    def self.handle_game_hosted(event)
      create!(
        id: event.data.fetch(:game_id),
        name: "Untitled game",
        current_turn: {timer: event.data.fetch(:turn_timer).to_i, number: 0}
      )
    end

    def build_slack_new_turn_message(event_data)
      "Game #{name} Turn #{event_data[:turn]} <!channel>
#{ip_address}"
    end

    def build_slack_timer_message(action, player = nil)
      player_name = player&.slack_name || "Unknown player"
      "#{player_name} #{action} the turn timer for game #{name}"
    end

    def turn
      current_turn[:number]
    end

    def ends_at
      Time.at(current_turn[:ends_at].to_i)
    end
  end
end
