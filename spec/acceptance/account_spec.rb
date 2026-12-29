# frozen_string_literal: true

describe "Controller::AccountController", type: :feature do
  include RSpecFrontendServiceMixin

  context "with toggle data_frontend_new_account_page enabled" do
    include_context "with feature flag", "data-frontend-new-account-page"

    it_behaves_like "an api restricted path", "/account"

    describe "GET /account" do
      it "shows the account page" do
        get "/account", {}, { "rack.session" => { email_address: "text@email.com" } }

        expect(last_response.status).to eq 200
        expect(last_response.body).to have_title "Account details – GOV.UK"
        expect(last_response.body).to have_css "h1", text: "Account details"
      end
    end
  end

  context "without toggle data_frontend_new_account_page enabled" do
    describe "GET /account" do
      it "returns a 404" do
        get "/account"

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_title "Page not found – GOV.UK"
      end
    end
  end
end
