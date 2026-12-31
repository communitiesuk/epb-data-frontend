# frozen_string_literal: true

describe "Acceptance::Layout", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /" do
    context "when not signed in" do
      before do
        get "/"
      end

      it "tab value is the same as the main header value" do
        expect(last_response.body).to have_title "Get energy performance of buildings data – GOV.UK"
      end

      it "includes the gov header" do
        expect(last_response.body).to have_link "Get energy performance of buildings data"
      end

      it "does allows indexing but not following by crawlers" do
        expect(last_response.body).to include '<meta name="robots" content="nofollow">'
      end

      it "does not display the sign out button" do
        expect(last_response.body).to have_no_link "My account", href: "/api/my-account"
      end

      it "has a link in the footer for the accessibility statement" do
        expect(last_response.body).to have_css "footer ul.govuk-footer__inline-list li:nth-child(1) a", text: "Accessibility"
        expect(last_response.body).to have_link "Accessibility", href: "/accessibility-statement"
      end

      it "has a link in the footer for the cookies page" do
        expect(last_response.body).to have_css "footer ul.govuk-footer__inline-list li:nth-child(2) a", text: "Cookies"
        expect(last_response.body).to have_link "Cookies", href: "/cookies"
      end

      it "includes the cookie banner" do
        expect(last_response.body).to include "govuk-cookie-banner"
      end

      it "does not display the One Login link" do
        expect(last_response.body).to have_no_link("GOV.UK One Login", href: "https://home.account.gov.uk")
      end

      it "does not display the Sign out link" do
        expect(last_response.body).to have_no_button "Sign out"
      end
    end

    context "when in integration" do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("STAGE").and_return("integration")
        get "/"
      end

      it "includes the test site banner" do
        expect(last_response.body).to include("govuk-phase-banner")
        expect(last_response.body).to include("Integration")
        expect(last_response.body).not_to include("Beta")
      end
    end

    context "when in staging" do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("STAGE").and_return("staging")
        get "/"
      end

      it "includes the test site banner" do
        expect(last_response.body).to include("govuk-phase-banner")
        expect(last_response.body).to include("Staging")
        expect(last_response.body).not_to include("Beta")
      end
    end

    context "when in production" do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("STAGE").and_return("production")
        get "/"
      end

      it "includes the feedback banner" do
        expect(last_response.body).to include("govuk-phase-banner")
        expect(last_response.body).to include("Beta")
      end
    end

    context "when a user is signed in" do
      before do
        get "/", {}, { "rack.session" => { email_address: "test@foo.com" } }
      end

      it "displays the my account button" do
        expect(last_response.body).to have_link("My account", href: "/api/my-account")
      end

      it "displays the One Login link" do
        expect(last_response.body).to have_link("GOV.UK One Login", href: "https://home.account.gov.uk")
      end

      it "displays the Sign out link" do
        expect(last_response.body).to have_button "Sign out"
      end
    end

    context "when on the opt-out journey" do
      before do
        get "/opt-out"
      end

      it "does not show 'gov header' banner text" do
        expect(last_response.body).to have_no_link "Get energy performance of buildings data"
      end

      it "does not allow indexing or following by crawlers" do
        expect(last_response.body).to include('<meta name="robots" content="noindex, nofollow">')
      end
    end
  end
end
