require_relative "../spec_helper"

module Notifications
  RSpec.describe SlackNotifier do
    include InMemoryEventStore

    def game_id
      "2d3e49d1-ff3f-4326-9e30-73463f349a84"
    end

    def game_slack_token
      "xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b"
    end

    def game_slack_channel
      "#arkency58"
    end

    def game_ip_address
      "10.4.0.28"
    end

    def player_2
      "95692a5a-04c4-4467-b1dc-76b095a76c4b"
    end

    def player_3
      "91488a8d-0e55-43e8-a95a-84ea0122cd0f"
    end

    def game_read_model
      ReadModel::GameReadModel.find_or_create_by!(
        id: game_id,
        slack_token: game_slack_token,
        slack_channel: game_slack_channel,
        ip_address: game_ip_address,
        name: "Arkency 135"
      )
    end

    def given(*domain_events)
      domain_events.each { |domain_event| event_store.publish(domain_event, stream_name: "Game$#{game_id}") }
    end

    specify("new turn notification") do
      game_read_model
      event = Game::NewTurnStarted.new(data: {turn: 1, game_id: game_id})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "Game Arkency 135 Turn 1 <!channel>\n10.4.0.28"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("ping last remaining player") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      game_read_model

      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "Turn <@slack_user>"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      given(
        Game::GameHosted.new(data: {turn_timer: 24.hours.to_i, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 1, player_id: player_1.id, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 2, player_id: player_2, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 3, player_id: player_3, game_id: game_id}),
        Game::NewTurnStarted.new(data: {turn: 1}),
        Game::PlayerEndedTurn.new(data: {slot: 3, game_id: game_id}),
        Game::PlayerEndedTurn.new(data: {slot: 2, game_id: game_id}),
        Game::PlayerDisconnected.new(data: {slot: 2, game_id: game_id})
      )
      expect(stub).to have_been_requested
    end

    specify("ping the remaining player known to the game read model") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      game_read_model.update!(registered_slots: {1 => player_1.id, 2 => player_2}, unfinished_player_ids: [player_1.id])
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(body: {"channel" => "#arkency58", "text" => "Turn <@slack_user>"})
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      given(Game::PlayerDisconnected.new(data: {slot: 2, game_id: game_id}))

      expect(stub).to have_been_requested
    end

    specify("ping the player who did not end the turn before the first turn") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      game_read_model

      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "Turn <@slack_user>"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      given(
        Game::GameHosted.new(data: {turn_timer: 24.hours.to_i, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 1, player_id: player_1.id, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 2, player_id: player_2, game_id: game_id}),
        Game::PlayerEndedTurn.new(data: {slot: 2, game_id: game_id}),
        Game::PlayerDisconnected.new(data: {slot: 2, game_id: game_id})
      )
      expect(stub).to have_been_requested
    end

    specify("ping multiple remaining players") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      player_2 = Player.create!(
        steam_name: "anohter_player",
        slack_name: "anohter_player",
        slack_identifier: "some_hidden_identifier"
      )
      ReadModel::GameReadModel.find_or_create_by!(
        id: game_id,
        slack_token: game_slack_token,
        slack_channel: game_slack_channel,
        ip_address: game_ip_address,
        number_of_remaining_players_to_notify: 2
      )

      stub0 = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "Turn <@slack_user> <@some_hidden_identifier>"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      stub1 = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "Turn <@slack_user>"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      given(
        Game::GameHosted.new(data: {turn_timer: 24.hours.to_i, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 1, player_id: player_1.id, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 2, player_id: player_2.id, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 3, player_id: player_3, game_id: game_id}),
        Game::NewTurnStarted.new(data: {turn: 1}),
        Game::PlayerEndedTurn.new(data: {slot: 3, game_id: game_id}),
        Game::PlayerDisconnected.new(data: {slot: 3, game_id: game_id}),
        Game::PlayerEndedTurn.new(data: {slot: 2, game_id: game_id}),
        Game::PlayerDisconnected.new(data: {slot: 2, game_id: game_id})
      )
      expect(stub0).to have_been_requested
      expect(stub1).to have_been_requested
    end

    specify("city founded notification") do
      game_read_model
      event = Game::CityFounded.new(data: {slot: 0, game_id: game_id})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "A new city has been founded in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("war status changed notification") do
      game_read_model
      event = Game::WarStatusChanged.new(data: {slot: 0, game_id: game_id})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "War status has changed in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("city puppeted notification") do
      game_read_model
      event = Game::CityConquered.new(data: {slot: 0, game_id: game_id, action: "puppeted"})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "A city has been puppeted in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("city annexed notification") do
      game_read_model
      event = Game::CityConquered.new(data: {slot: 0, game_id: game_id, action: "annexed"})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "A city has been annexed in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("city razing started notification") do
      game_read_model
      event = Game::CityConquered.new(data: {slot: 0, game_id: game_id, action: "razing_started"})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "A city is being razed in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("city conquered notification with legacy event without action") do
      game_read_model
      event = Game::CityConquered.new(data: {slot: 0, game_id: game_id})
      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "A city has been conquered in far away land"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
      event_store.publish(event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("timer reset notification") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      game = game_read_model
      game.update!(registered_slots: { 1 => player_1.id })

      stub = stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(
          body: {
            "channel" => "#arkency58",
            "text" => "slack_user reset the turn timer for game Arkency 135"
          },
          headers: {
            "Authorization" => "Bearer xoxb-302139800755-nR1O848GLyVS5ZfNNMpBLm0b",
            "Accept" => "application/json; charset=utf-8",
            "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
            "Content-Type" => "application/json"
          }
        )
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})

      given(
        Game::GameHosted.new(data: {turn_timer: 24.hours.to_i, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 1, player_id: player_1.id, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 2, player_id: player_2, game_id: game_id}),
        Game::PlayerRegistered.new(data: {slot_id: 3, player_id: player_3, game_id: game_id}),
        Game::NewTurnStarted.new(data: {turn: 1}),
      )

      timer_reset_event = Game::TimerReset.new(data: {slot: 1, game_id: game_id})
      event_store.publish(timer_reset_event, stream_name: game_id)
      expect(stub).to have_been_requested
    end

    specify("timer pause toggled notification") do
      player_1 = Player.create!(steam_name: "some_player", slack_name: "slack_user")
      game_read_model.update!(registered_slots: { 1 => player_1.id })
      stub = stub_slack_message("slack_user pressed the pause button on the turn timer for game Arkency 135")

      event_store.publish(Game::TimerPauseToggled.new(data: {slot: 1, game_id: game_id}), stream_name: game_id)

      expect(stub).to have_been_requested
    end

    specify("timer auto paused notification") do
      game_read_model
      stub = stub_slack_message(
        "The turn timer for game Arkency 135 has been paused automatically because a player disconnected mid-turn. " \
        "Right-click the turn timer to unpause it."
      )

      event_store.publish(Game::TimerAutoPaused.new(data: {slot: 4, game_id: game_id}), stream_name: game_id)

      expect(stub).to have_been_requested
    end

    specify("timer auto paused notification mentions players who are online") do
      game_read_model
      player_1 = Player.create!(steam_name: "player_1", slack_name: "slack_user", slack_identifier: "U1")
      player_2 = Player.create!(steam_name: "player_2", slack_name: "other_user", slack_identifier: "U2")
      player_3 = Player.create!(steam_name: "player_3", slack_name: "gone_user", slack_identifier: "U3")
      [player_1, player_2, player_3].each.with_index(1) do |player, slot|
        event_store.append(Game::PlayerRegistered.new(data: {slot_id: slot, player_id: player.id, game_id: game_id}), stream_name: "Game$#{game_id}")
      end
      event_store.append(Game::PlayerConnected.new(data: {slot: 1, game_id: game_id}), stream_name: "Game$#{game_id}")
      event_store.append(Game::PlayerConnected.new(data: {slot: 2, game_id: game_id}), stream_name: "Game$#{game_id}")
      event_store.append(Game::PlayerConnected.new(data: {slot: 3, game_id: game_id}), stream_name: "Game$#{game_id}")
      event_store.append(Game::PlayerDisconnected.new(data: {slot: 3, game_id: game_id}), stream_name: "Game$#{game_id}")
      stub = stub_slack_message(
        "The turn timer for game Arkency 135 has been paused automatically because a player disconnected mid-turn. " \
        "<@U1> <@U2>, right-click the turn timer to unpause it."
      )

      event_store.publish(Game::TimerAutoPaused.new(data: {slot: 1, game_id: game_id}), stream_name: "Game$#{game_id}")

      expect(stub).to have_been_requested
    end

    specify("timer auto unpaused notification") do
      game_read_model
      stub = stub_slack_message("The turn timer for game Arkency 135 has been unpaused automatically")

      event_store.publish(Game::TimerAutoUnpaused.new(data: {slot: 3, game_id: game_id}), stream_name: game_id)

      expect(stub).to have_been_requested
    end

    def stub_slack_message(text)
      stub_request(:post, "https://slack.com/api/chat.postMessage")
        .with(body: {"channel" => game_slack_channel, "text" => text})
        .to_return(status: 200, body: {ok: true}.to_json, headers: {})
    end

    specify("report a failed notification to Honeybadger") do
      allow(Honeybadger).to receive(:notify)
      game_read_model
      stub_request(:post, "https://slack.com/api/chat.postMessage").to_return(status: 502, body: "Bad Gateway")
      event = Game::NewTurnStarted.new(data: {turn: 1, game_id: game_id})

      expect { SlackNotifier.new(event_store: event_store).call(event) }.to raise_error(JSON::ParserError)
      expect(Honeybadger).to have_received(:notify).with(instance_of(JSON::ParserError))
    end
  end
end
