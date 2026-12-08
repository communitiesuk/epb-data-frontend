# frozen_string_literal: true

describe "Acceptance::DeleteAccount", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "an api restricted path", "/api/my-account/delete-account"
  it_behaves_like "an api restricted path", "/api/my-account/delete-account", method: :post

  describe "GET /api/my-account/delete-account" do
    context "when the user is authenticated" do
      before do
        get "/api/my-account/delete-account", {}, {
          "rack.session" => {
            id_token: "test-user-id",
            email_address: "test@example.com",
          },
        }
      end

      it "returns status 200" do
        expect(last_response.status).to eq(200)
      end

      it "has cache-control no-store" do
        expect(last_response.headers["cache-control"]).to eq "no-store"
      end

      it "has the correct header" do
        expect(last_response.body).to have_css("h1.govuk-heading-xl", text: "Delete your account")
      end

      it "shows explanatory text and OneLogin link" do
        expect(last_response.body).to include("This will not delete your GOV.UK One Login account. To delete your One Login account, ")
        expect(last_response.body).to have_link("follow the GOV.UK One Login guidance", href: "https://www.gov.uk/guidance/deleting-your-govuk-one-login")
      end

      it "shows a form that posts to /api/delete-account and a warning button" do
        expect(last_response.body).to include 'form action="/api/my-account/delete-account" method="post"'
        expect(last_response.body).to have_field "authenticity_token", type: "hidden", visible: :hidden
        expect(last_response.body).to have_button "Delete account", id: "confirm-delete-account", class: "govuk-button--warning"
      end

      it "has a back link to the account page" do
        expect(last_response.body).to have_link "Back", href: "/api/my-account"
      end

      it "shows the my account link as current" do
        expect(last_response.body).to have_link "My account" do |link|
          expect(link["aria-current"]).to eq "true"
          expect(link).to have_xpath XPath.current.parent[XPath.attr(:class).contains("govuk-service-navigation__item--active")]
        end
      end
    end
  end

  describe "POST /api/my-account/delete-account" do
    context "when the user is authenticated" do
      let(:delete_user_use_case) { instance_double(UseCase::DeleteUser) }
      let(:app) do
        Rack::Builder.new do
          run FrontendService.new
        end
      end

      before do
        allow(delete_user_use_case).to receive(:execute)
        allow(UseCase::DeleteUser).to receive(:new).and_return(delete_user_use_case)

        post "/api/my-account/delete-account", {}, {
          "rack.session" => {
            user_id: "user-id",
            id_token: "test-user-id",
            email_address: "test@example.com",
          },
        }
      end

      it "redirects to gov.uk one login sign-out" do
        expect(last_response.status).to eq(302)
        delete_state = last_request.env["rack.session"]["delete_state"]
        expect(delete_state).not_to be_nil
        expect(last_response.location).to match "https://oidc.integration.account.gov.uk/logout?id_token_hint=test-user-id&post_logout_redirect_uri=http%3A%2F%2Fexample.org%2Faccount-deleted&state=#{delete_state}"
      end

      it "calls the delete use case" do
        expect(delete_user_use_case).to have_received(:execute).with("user-id")
      end

      it "replaces the state" do
        expect(last_request.env["rack.session"].keys).to eq %w[delete_state]
      end
    end
  end
end
