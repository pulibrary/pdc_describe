# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Home Page", type: :request do
  describe "GET /" do
    context "Authenticated user" do
      let(:email) { "pul123@princeton.edu" }
      let(:user) { FactoryBot.create :user, email:, uid: "pul123", given_name: "Toni", full_name: "Toni Morrison" }
      before do
        sign_in user
      end

      it "displays the user's email" do
        get root_path
        expect(response.body.include?("Welcome, Toni")).to be true
      end

      it "displays the user actions menu" do
        get root_path
        expect(response.body.include?("Log Out")).to be true
      end
    end

    context "Unauthenticated user" do
      it "shows the Entra login button" do
        get root_path
        expect(response.body).to include("Log In")
        expect(response.body).to include(user_entra_id_omniauth_authorize_path)
        expect(response.body).not_to include("/users/auth/cas")
      end
    end
  end
end
