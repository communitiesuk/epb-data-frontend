# frozen_string_literal: true

describe "Controller::CookieController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /cookies" do
    context "when cookies page rendered" do
      before do
        get "http://get-energy-performance-data/cookies"
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the cookies page heading" do
        expect(last_response.body).to have_text "Cookies on our service"
      end

      it "displays the cookies page sub heading" do
        expect(last_response.body).to have_text "Cookies that measure website use"
      end

      it "displays the cookies page contents" do
        expect(last_response.body).to have_text(
          "Cookies are files saved on your phone, tablet or computer when you visit a website.",
        )
      end
    end
  end

  describe "POST /cookies" do
    context "when cookie options are submitted opting out" do
      before do
        post "/cookies", { cookies_setting: "false" }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/cookies?success=true"
      end

      it "sets the cookie_consent cookie to false" do
        expect(rack_mock_session.cookie_jar["cookie_consent"]).to eq "false"
      end
    end

    context "when cookie options are submitted opting in" do
      before do
        post "/cookies", { cookies_setting: "true" }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/cookies?success=true"
      end

      it "sets the cookie_consent cookie to true" do
        expect(rack_mock_session.cookie_jar["cookie_consent"]).to eq "true"
      end
    end

    context "when no values are submitted" do
      before do
        post "/cookies", { cookies_setting: nil }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/cookies?success=true"
      end

      it "sets the cookie_consent cookie to true" do
        expect(rack_mock_session.cookie_jar["cookie_consent"]).to eq "true"
      end
    end

    context "when someone hijacks the cookie_setting values and submits" do
      before do
        post "/cookies", { cookies_setting: "potentiallydodgyvalue" }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/cookies?success=true"
      end

      it "sets the cookie_consent cookie to true" do
        expect(rack_mock_session.cookie_jar["cookie_consent"]).to eq "true"
      end
    end
  end
end
