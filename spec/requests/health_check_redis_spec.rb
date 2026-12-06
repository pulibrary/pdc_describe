# frozen_string_literal: true
require "rails_helper"

RSpec.describe "Health Check Redis connections", type: :request do
  let(:redis_provider_config) do
    HealthMonitor.configuration.providers.find { |provider| provider.is_a?(PULRedis) }.configuration
  end

  it "reuses a shared connection pool instead of opening a new Redis client per check" do
    expect(redis_provider_config.connection).to be_a(ConnectionPool)

    allow(Redis).to receive(:new).and_call_original
    3.times { get "/health.json" }
    expect(Redis).not_to have_received(:new)
  end
end
