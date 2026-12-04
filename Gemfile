source "https://rubygems.org"

git_source(:github) do |repo_name|
  repo_name = "#{repo_name}/#{repo_name}" unless repo_name.include?("/")
  "https://github.com/#{repo_name}.git"
end

ruby "3.4.13"

gem "rails", "~> 7.2.0"
gem "bootsnap"
gem "dotenv-rails"
gem "puma"
gem "pg"
gem "will_paginate", "~> 3.1"
gem "honeybadger"
gem "sprockets-rails"
gem "lograge"
gem "csv"

gem "slack-ruby-client", "~> 1.0"
gem 'faraday-net_http_persistent'

gem "rails_event_store", "~> 2.16.0"
gem "ruby_event_store-rspec", "~> 2.16.0"

group :development, :test do
  gem "byebug", platform: :mri
  gem "rspec-rails"
  gem "webmock"
end

group :development do
  gem "listen"
end
