require "rails_helper"

RSpec.describe "posting to the game channel" do
  def say(password)
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials("", password)
    post "/games/say", params: {text: "hi", game_id: "unknown"}, headers: {"HTTP_AUTHORIZATION" => credentials}
  end

  it "rejects a wrong password" do
    say("wrong")

    expect(response).to have_http_status(:unauthorized)
  end

  it "accepts the password from SAY_PASSWORD" do
    say(ENV.fetch("SAY_PASSWORD"))

    expect(response).to have_http_status(:ok)
  end
end
