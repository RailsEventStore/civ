require "domain_event"

module Game
  PlayerConnected = Class.new(DomainEvent)
  PlayerDisconnected = Class.new(DomainEvent)
  PlayerEndedTurn = Class.new(DomainEvent)
  PlayerEndTurnCancelled = Class.new(DomainEvent)
  NewTurnStarted = Class.new(DomainEvent)
  GameHosted = Class.new(DomainEvent)
  PlayerRegistered = Class.new(DomainEvent)
  PlayerUnregistered = Class.new(DomainEvent)
  PlayerSlotfhulnessIncreased = Class.new(DomainEvent)
  TimerReset = Class.new(DomainEvent)
  TimerPauseToggled = Class.new(DomainEvent)
  TimerAutoPaused = Class.new(DomainEvent)
  TimerAutoUnpaused = Class.new(DomainEvent)
  CityFounded = Class.new(DomainEvent)
  WarStatusChanged = Class.new(DomainEvent)
  CityConquered = Class.new(DomainEvent)

  HostGame = Struct.new(:game_id, :turn_timer)
  RegisterPlayer = Struct.new(:game_id, :player_id, :slot_id)
  UnregisterPlayer = Struct.new(:game_id, :player_id, :slot_id)
end

require "game/game"
require "game/service"
require "game/current_turn"
require "game/players"
require "game/online_players"
