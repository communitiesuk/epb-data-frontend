# frozen_string_literal: true

describe "Acceptance::AccountDeleted", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /account-deleted" do
    context "when accessed with a matching state" do
      before do
        get "/account-deleted", { state: "123" }, { "rack.session" => { delete_state: "123" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq(200)
      end

      it "has the correct header" do
        expect(last_response.body).to have_css("h1.govuk-heading-xl", text: "Delete your account")
      end

      it "shows the confirmation message" do
        expect(last_response.body).to include("Your account has been deleted")
      end

      it "does not have a back link to the account page" do
        expect(last_response.body).to have_no_css("a.govuk-back-link")
      end

      it "clears the session" do
        expect(last_request.env["rack.session"]).to be_empty
      end
    end

    context "when accessed with non-matching state" do
      it "returns a redirect to home" do
        get "/account-deleted", { state: "123" }, { "rack.session" => { delete_state: "xxx" } }
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/"
      end
    end

    context "when accessed with no server-side state" do
      it "returns a redirect to home" do
        get "/account-deleted", { state: "123" }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/"
      end
    end

    context "when accessed with no state" do
      it "returns a redirect to home" do
        get "/account-deleted"

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/"
      end
    end
  end
end
