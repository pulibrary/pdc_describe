# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Health Check Redis connections" do
  let(:provider) { HealthMonitor.configuration.providers.find { |p| p.is_a?(PULRedis) } }

  # health-monitor-rails rebuilds its pool on every call to #redis unless it is
  # handed a ConnectionPool, which leaked a socket per check (i8133).
  it "reuses the configured connection pool on every check" do
    expect(provider.configuration.connection).to be_a(ConnectionPool)
    expect(provider.send(:redis)).to be(provider.configuration.connection)
    expect(provider.send(:redis)).to be(provider.send(:redis))
  end
end
