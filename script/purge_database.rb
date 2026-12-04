events_to_delete = %w[
  Game::PlayerConnected
  Game::PlayerDisconnected
  Game::PlayerEndedTurn
  Game::PlayerEndTurnCancelled
  Game::NewTurnStarted
]

old_event_ids = ActiveRecord::Base.sanitize_sql_array([<<~SQL, Time.current - 2.days, events_to_delete])
  SELECT event_id FROM event_store_events WHERE created_at < ? AND event_type IN (?)
SQL

ActiveRecord::Base.transaction do
  ActiveRecord::Base.connection.execute("DELETE FROM event_store_events_in_streams WHERE event_id IN (#{old_event_ids})")
  ActiveRecord::Base.connection.execute("DELETE FROM event_store_events WHERE event_id IN (#{old_event_ids})")
end

PitbossEntry.delete_all
