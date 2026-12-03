# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "an opt-out restricted path", "/opt-out/name"
  it_behaves_like "an opt-out restricted path", "/opt-out/name", method: :post

  describe "GET /opt-out/name" do
    context "with a valid session" do
      before do
        get "/opt-out/name", {}, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "contains the correct h1 header" do
        expect(last_response.body).to have_css "h1", text: "What is your full name?"
      end

      include_examples "opt-out layout"

      it "has the label and input for the name" do
        expect(last_response.body).to have_field "Full name", type: "text", name: "name"
      end

      it "has the correct Continue button" do
        expect(last_response.body).to have_button "Continue", type: "submit"
      end
    end

    context "when there is already a session" do
      it "is pre filled with the correct name value" do
        get "/opt-out/name", {}, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes", opt_out_name: "Joe Smith" } }

        expect(last_response.body).to have_css "div.govuk-form-group input#name[value='Joe Smith']"
      end
    end

    context "when there is no owner or occupant data" do
      it "redirects to the /opt-out page" do
        get "/opt-out/name", {}, { "rack.session" => { email_address: "email@test.com" } }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end

    context "when owner is no" do
      it "redirects to the /opt-out/ineligible page" do
        get "/opt-out/name", {}, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "no" } }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/ineligible"
      end
    end

    context "when owner and occutant is no" do
      it "redirects to the /opt-out/ineligible page" do
        get "/opt-out/name", {}, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "no", opt_out_occupant: "no" } }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/ineligible"
      end
    end
  end

  describe "POST /opt-out/name" do
    context "when there is a name in the input" do
      it "redirects to the certificate-details page" do
        post "/opt-out/name", { name: "Testy McTestFace" }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }

        expect(last_response.status).to eq 302
        expect(last_response.location).to include("/opt-out/certificate-details")
        expect(last_request.env["rack.session"]["opt_out_name"]).to eq "Testy McTestFace"
      end

      it "set the name to the session" do
        post "/opt-out/name", { name: "Testy McTestFace" }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }

        expect(last_request.env["rack.session"]["opt_out_name"]).to eq "Testy McTestFace"
      end
    end

    context "when the input is empty" do
      before do
        post "/opt-out/name", { name: " " }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the error summary" do
        expect(last_response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(last_response.body).to have_css("p#name-error", text: /Enter your full name/)
      end
    end

    context "when the input is longer than 255 characters empty" do
      before do
        post "/opt-out/name", { name: "256chars" * 32 }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the error summary" do
        expect(last_response.body).to have_css "div.govuk-error-summary"
      end

      it "display the selection error" do
        expect(last_response.body).to have_css "p#name-error", text: /Full name must be 255 characters or less/
      end
    end

    context "when the input includes html tags" do
      before do
        post "/opt-out/name", { name: "<h1>Testy McTest</h1>" }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(last_response.body).to have_css "div.govuk-error-summary"
      end

      it "displays the invalid text error" do
        expect(last_response.body).to have_css "p#name-error", text: /Invalid text/
      end
    end

    context "when the input includes incomplete tags" do
      before do
        post "/opt-out/name", { name: "<img src=http://cataas.com/cat" }, { "rack.session" => { email_address: "email@test.com", opt_out_owner: "yes" } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "displays the error summary" do
        expect(last_response.body).to have_css "div.govuk-error-summary"
      end

      it "displays the invalid text error" do
        expect(last_response.body).to have_css "p#name-error", text: /Invalid text/
      end
    end
  end
end
