# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out/reason" do
    context "when visiting the page in English" do
      before do
        get "/opt-out/reason"
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "has the correct title" do
        expect(last_response.body).to have_css "h1", text: "Why would you like to opt out your EPC?"
      end

      include_examples "opt-out layout"

      it "has the correct content for incorrect epc radio button" do
        expect(last_response.body).to have_field "My EPC is incorrect", type: "radio", with: "epc_incorrect", name: "reason"
      end

      it "has the correct content for epc advised radio button" do
        expect(last_response.body).to have_field "I have been advised by someone else", type: "radio", with: "epc_advised", name: "reason"
      end

      it "has the correct content for epc other radio button" do
        expect(last_response.body).to have_field "Other / Prefer not to say", type: "radio", with: "epc_other", name: "reason"
      end

      it "has a warning message" do
        expect(last_response.body).to have_css "div.govuk-warning-text", text: "Opting out an EPC for the purpose of securing grant funding is fraud."
      end

      it "has a continue button" do
        expect(last_response.body).to have_button "Continue", type: "submit"
      end
    end

    context "when visiting the page in welsh" do
      it "has the correct title" do
        get "/opt-out/reason", { lang: "cy" }

        expect(last_response.body).to have_css "h1", text: "Pam hoffech chi optio’ch EPC allan?"
      end
    end
  end

  describe "POST /opt-out/reason" do
    context "when submitting without selecting a reason" do
      it "contains the required GDS error summary" do
        post "/opt-out/reason"

        expect(last_response.body).to have_css("div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem")
        expect(last_response.body).to have_css("div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select a reason for opting out")
        expect(last_response.body).to have_link("Select a reason for opting out", href: "#reason-error")
      end
    end

    context "when selecting the incorrect reason" do
      before do
        post "/opt-out/reason", { reason: "epc_incorrect" }
      end

      it "redirects to '/opt-out/incorrect-epc'" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/incorrect-epc"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_incorrect_epc"]).to be true
      end
    end

    context "when selecting the advised reason" do
      before do
        post "/opt-out/reason", { reason: "epc_advised" }
      end

      it "redirects to '/opt-out/advised-by-third-party'" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/advised-by-third-party"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_advised_epc"]).to be true
      end
    end

    context "when selecting the other reason" do
      before do
        post "/opt-out/reason", { reason: "epc_other" }
      end

      it "redirects to '/opt-out/advised-by-third-party'" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/owner"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_other_reason"]).to be true
      end
    end
  end
end
