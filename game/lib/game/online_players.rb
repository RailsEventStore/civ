require "rails_event_store"

module Game
  class OnlinePlayers
    Result = Struct.new(:player_ids)
    private_constant :Result

    def initialize(event_store)
      @event_store = event_store
    end

    def call(stream_name)
      state = RailsEventStore::Projection
        .from_stream(stream_name)
        .init(method(:initial_state))
        .when(PlayerRegistered, method(:handle_player_registered))
        .when(PlayerConnected, method(:handle_player_connected))
        .when(PlayerDisconnected, method(:handle_player_disconnected))
        .run(@event_store, count: 10_000)
      Result.new(state[:player_ids])
    end

    private

    def initial_state
      {registered_slots: {}, player_ids: []}
    end

    def handle_player_registered(state, event)
      state[:registered_slots][event.data.fetch(:slot_id)] = event.data.fetch(:player_id)
      state
    end

    def handle_player_connected(state, event)
      state[:player_ids] |= [state[:registered_slots][event.data.fetch(:slot)]].compact
      state
    end

    def handle_player_disconnected(state, event)
      state[:player_ids].delete(state[:registered_slots][event.data.fetch(:slot)])
      state
    end
  end
end
