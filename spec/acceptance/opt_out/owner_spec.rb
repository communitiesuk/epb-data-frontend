# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out/owner" do
    context "when opt out other reason is set in the session" do
      before do
        get "/opt-out/owner", {}, { "rack.session" => { opt_out_other_reason: true } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "contains the correct h1 header" do
        expect(last_response.body).to have_css "h1", text: "Are you the legal owner of the property that you want to opt out?"
      end

      include_examples "opt-out layout"

      it "has the Yes radio button" do
        expect(last_response.body).to have_field "Yes", type: "radio", name: "owner", with: "yes"
      end

      it "has the No radio button" do
        expect(last_response.body).to have_field "No", type: "radio", name: "owner", with: "no"
      end

      it "has the correct Continue button" do
        expect(last_response.body).to have_button "Continue", type: "submit"
      end

      it "shows a back link and redirects to previous page" do
        expect(last_response.body).to have_link "Back", href: "/opt-out/reason"
      end
    end

    context "when owner and occupant and other reason are set" do
      it "removes owner and occupant data from the session" do
        get "/opt-out/owner", {}, { "rack.session" => { opt_out_other_reason: true, opt_out_owner: "yes", opt_out_occupant: "yes" } }

        expect(last_request.env["rack.session"]["opt_out_owner"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_occupant"]).to be_nil
      end
    end

    context "when there is no session data" do
      it "completes POST and redirects to opt-out start page" do
        get "/opt-out/owner"

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end
  end

  describe "POST /opt-out/owner" do
    context "when yes radio button is selected" do
      before do
        post "/opt-out/owner", { owner: "yes" }
      end

      it "redirects to the login page" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/login?referer=opt-out"
      end

      it "sets the session value" do
        expect(last_request.env["rack.session"]["opt_out_owner"]).to eq "yes"
      end
    end

    context "when the 'no' radio button is selected" do
      before do
        post "/opt-out/owner", { owner: "no" }
      end

      it "redirects to the login page" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/occupant"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_owner"]).to eq "no"
      end
    end

    context "when the user has not made a selection" do
      before do
        post "/opt-out/owner"
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the error summary" do
        expect(last_response.body).to have_css "div.govuk-error-summary"
      end

      it "display the selection error" do
        expect(last_response.body).to have_css "p#owner-error", text: /Select whether you are the legal owner/
      end
    end
  end
end
