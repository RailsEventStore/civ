require "rails_helper"

RSpec.describe "glue entries with domain events" do
  def event_store
    Rails.configuration.event_store
  end

  specify("NewTurnStarted") do
    PitbossEntry.create(timestamp: 0, value: 61, entry_type: "NewTurnStarted", game_name: "dummy")
    expect(event_store).to(have_published(an_event(Game::NewTurnStarted).with_data(turn: 61, game_id: "dummy")))
  end

  specify("PlayerEndedTurn") do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "PlayerEndedTurn", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::PlayerEndedTurn).with_data(slot: 4, game_id: "dummy")))
  end

  specify("PlayerEndTurnCancelled") do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "PlayerEndTurnCancelled", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::PlayerEndTurnCancelled).with_data(slot: 4, game_id: "dummy")))
  end

  specify("PlayerConnected") do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "PlayerConnected", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::PlayerConnected).with_data(slot: 4, game_id: "dummy")))
  end

  specify("PlayerDisconnected") do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "PlayerDisconnected", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::PlayerDisconnected).with_data(slot: 4, game_id: "dummy")))
  end

  specify do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "PlayerDisconnected", game_name: "dummy")
    PitbossEntry.last.update(entry_type: "PlayerConnected")

    expect(event_store).not_to(have_published(an_event(Game::PlayerConnected)))
  end

  specify do
    PitbossEntry.new(timestamp: 0, value: 4, entry_type: "PlayerDisconnected", game_name: "dummy")

    expect(event_store).not_to(have_published(an_event(Game::PlayerDisconnected)))
  end

  specify("TimerReset") do
    PitbossEntry.create(timestamp: 0, value: 5, entry_type: "TimerReset", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::TimerReset).with_data(slot: 5, game_id: "dummy")))
  end

  specify("TimerPauseToggled") do
    PitbossEntry.create(timestamp: 0, value: 1, entry_type: "TimerPauseToggled", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::TimerPauseToggled).with_data(slot: 1, game_id: "dummy")))
  end

  specify("TimerAutoPaused") do
    PitbossEntry.create(timestamp: 0, value: 4, entry_type: "TimerAutoPaused", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::TimerAutoPaused).with_data(slot: 4, game_id: "dummy")))
  end

  specify("TimerAutoUnpaused") do
    PitbossEntry.create(timestamp: 0, value: 3, entry_type: "TimerAutoUnpaused", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::TimerAutoUnpaused).with_data(slot: 3, game_id: "dummy")))
  end

  specify("CityFounded") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "CityFounded", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::CityFounded).with_data(slot: 0, game_id: "dummy")))
  end

  specify("WarStatusChanged") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "WarStatusChanged", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::WarStatusChanged).with_data(slot: 0, game_id: "dummy")))
  end

  specify("CityConquered legacy entry defaults action to conquered") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "CityConquered", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::CityConquered).with_data(slot: 0, game_id: "dummy", action: "conquered")))
  end

  specify("CityPuppeted") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "CityPuppeted", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::CityConquered).with_data(slot: 0, game_id: "dummy", action: "puppeted")))
  end

  specify("CityAnnexed") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "CityAnnexed", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::CityConquered).with_data(slot: 0, game_id: "dummy", action: "annexed")))
  end

  specify("CityRazingStarted") do
    PitbossEntry.create(timestamp: 0, value: 0, entry_type: "CityRazingStarted", game_name: "dummy")

    expect(event_store).to(have_published(an_event(Game::CityConquered).with_data(slot: 0, game_id: "dummy", action: "razing_started")))
  end
end
