# frozen_string_literal: true

describe "Acceptance::SignOut", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /signed-out" do
    before do
      get "/signed-out"
    end

    it "returns status 200" do
      expect(last_response.status).to eq 200
    end

    it "has correct header" do
      expect(last_response.body).to have_css("h1", text: "You have been signed out")
    end

    it "displays the title the same as the main header value" do
      expect(last_response.body).to have_title "You have been signed out – GOV.UK"
    end

    it "the one login link is included" do
      expect(last_response.body).to have_link "GOV.UK One Login", href: "/login/authorize?referer=api/my-account"
    end

    it "includes the link text" do
      expect(last_response.body).to have_css "p", text: "To go back, sign in to our service using"
    end

    it "the page does not include the sign out link" do
      expect(last_response.body).to have_no_button "Sign out"
    end
  end

  describe "POST /sign-out" do
    let(:id_token) do
      "eyJhbGciOiJSUzI1NiIsImtpZCI6IjFlOWdkazcifQ.ewogImlzcyI6ICJodHRwOi8vc2VydmVyLmV4YW1wbGUuY29tIiwKICJzdWIiOiAiMjQ4Mjg"
    end

    context "with a session" do
      before do
        post "/sign-out", {}, { "rack.session" => { id_token:, email_address: "test@example.com" } }
      end

      it "redirects to the OneLogin authorization URL with the correct host and path" do
        expect(last_response.status).to eq 303

        uri = URI(ENV["ONELOGIN_HOST_URL"])
        uri.path = "/logout"
        uri.query = URI.encode_www_form(id_token_hint: id_token, post_logout_redirect_uri: "http://example.org/signed-out")

        expect(last_response.location).to eq uri.to_s
      end

      it "clear the session" do
        expect(last_request.env["rack.session"]).not_to include "id_token"
      end
    end

    context "without a session" do
      before do
        post "/sign-out"
      end

      it "redirects to the signed out page" do
        expect(last_response.status).to eq 303
        expect(last_response.location).to eq "http://example.org/signed-out"
      end
    end
  end

  describe "GET /sign-out" do
    let(:id_token) do
      "eyJhbGciOiJSUzI1NiIsImtpZCI6IjFlOWdkazcifQ.ewogImlzcyI6ICJodHRwOi8vc2VydmVyLmV4YW1wbGUuY29tIiwKICJzdWIiOiAiMjQ4Mjg"
    end

    context "with a session" do
      before do
        get "/sign-out", {}, { "rack.session" => { id_token:, email_address: "test@example.com" } }
      end

      it "redirects to the OneLogin authorization URL with the correct host and path" do
        expect(last_response.status).to eq 303

        uri = URI(ENV["ONELOGIN_HOST_URL"])
        uri.path = "/logout"
        uri.query = URI.encode_www_form(id_token_hint: id_token, post_logout_redirect_uri: "http://example.org/signed-out")

        expect(last_response.location).to eq uri.to_s
      end

      it "clear the session" do
        expect(last_request.env["rack.session"]).not_to include "id_token"
      end
    end

    context "without a session" do
      before do
        get "/sign-out"
      end

      it "redirects to the signed out page" do
        expect(last_response.status).to eq 303
        expect(last_response.location).to eq "http://example.org/signed-out"
      end
    end
  end
end
