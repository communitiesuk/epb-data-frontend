# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out/occupant" do
    context "when there is session data" do
      before do
        get "/opt-out/occupant", {}, { "rack.session" => { opt_out_owner: "no" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the title as expected" do
        expect(last_response.body).to have_css "h1", text: "Do you live in the property that you want to opt-out?"
      end

      include_examples "opt-out layout"

      it "has the correct content for yes I live in the property radio button" do
        expect(last_response.body).to have_field "Yes", type: "radio", name: "occupant", with: "yes"
      end

      it "has the correct content for no I do not live in the property radio button" do
        expect(last_response.body).to have_field "No", type: "radio", name: "occupant", with: "no"
      end

      it "has a continue button" do
        expect(last_response.body).to have_button "Continue"
      end
    end

    context "when there is no session data" do
      before do
        get "/opt-out/occupant"
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
      end

      it "completes POST and redirects to owner" do
        expect(last_response.location).to eq "http://example.org/opt-out/owner"
      end
    end
  end

  describe "POST /opt-out/occupant" do
    context "when submitting without selecting whether occupant or not" do
      it "contains the required GDS error summary" do
        post "/opt-out/occupant"

        expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
        expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select if you live in the property"
        expect(last_response.body).to have_link "Select if you live in the property", href: "#occupant-error"
      end
    end

    context "when the 'yes' radio button is selected" do
      before do
        post "/opt-out/occupant", { occupant: "yes" }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
      end

      it "redirects to the login page" do
        expect(last_response.location).to eq "http://example.org/login?referer=opt-out"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_occupant"]).to eq "yes"
      end
    end

    context "when the 'no' radio button is selected" do
      before do
        post "/opt-out/occupant", { occupant: "no" }
      end

      it "returns status 302" do
        expect(last_response.status).to eq 302
      end

      it "redirects to the ineligible page" do
        expect(last_response.location).to eq "http://example.org/opt-out/ineligible"
      end

      it "has the session value" do
        expect(last_request.env["rack.session"]["opt_out_occupant"]).to eq "no"
      end
    end
  end
end
