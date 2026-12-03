module Stats
  class StatsCollector
    def initialize(logger: nil, event_store:)
      @event_store = event_store
      @logger = logger
    end

    def call(event)
      game = ReadModel::GameReadModel.find_by(id: event.data[:game_id])
      return unless game

      case event
      when Game::NewTurnStarted
        increment_players_turn_counters(game.registered_slots.values, game.id, turns_started(event.data.fetch(:turn)))
      when Game::PlayerDisconnected
        maybe_increment_last_player_counter(game.unfinished_player_ids, game.id, game.turn)
      end

    rescue => e
      error_message = "Error in Stats::StatsCollector: #{e.inspect}"
      @logger.warn(error_message) if @logger
      Honeybadger.notify(e)
      raise if Rails.env.test?
    end

    private

    def turns_started(turn_number)
      turn_number == 1 ? 2 : 1
    end

    def increment_players_turn_counters(player_ids, game_id, turns)
      player_ids.each do |player_id|
        ReadModel::PlayerStat
          .find_or_initialize_by(player_id: player_id, game_id: "all")
          .tap do |stat_read_model|
            stat_read_model.turns_taken += turns
            stat_read_model.save!
          end
      end

      player_ids.each do |player_id|
        ReadModel::PlayerStat
          .find_or_initialize_by(player_id: player_id, game_id: game_id)
          .tap do |stat_read_model|
            stat_read_model.turns_taken += turns
            stat_read_model.save!
          end
      end
    end

    def maybe_increment_last_player_counter(player_ids, game_id, turn_number)
      return unless player_ids.size == 1
      return if already_incremented?(game_id, turn_number)

      ReadModel::PlayerStat
        .find_or_initialize_by(player_id: player_ids.first, game_id: "all")
        .tap do |stat_read_model|
          stat_read_model.turns_last += 1
          stat_read_model.save!
        end

      ReadModel::PlayerStat
        .find_or_initialize_by(player_id: player_ids.first, game_id: game_id)
        .tap do |stat_read_model|
          stat_read_model.turns_last += 1
          stat_read_model.save!
        end

      publish_slothfulness_increased(game_id, turn_number)
    end

    def already_incremented?(game_id, turn_number)
      event_store
        .read
        .stream("Slothfulness$#{game_id}")
        .of_type([Game::PlayerSlotfhulnessIncreased])
        .to_a
        .any? { |event| event.data.fetch(:turn_number) == turn_number }
    end

    def publish_slothfulness_increased(game_id, turn_number)
      event_store.publish(
        Game::PlayerSlotfhulnessIncreased.new(data: {game_id: game_id, turn_number: turn_number}),
        stream_name: "Slothfulness$#{game_id}"
      )
    end

    attr_reader :event_store
  end
end
