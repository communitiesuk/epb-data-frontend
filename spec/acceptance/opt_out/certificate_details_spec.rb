# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "an opt-out restricted path", "/opt-out/certificate-details"
  it_behaves_like "an opt-out restricted path", "/opt-out/certificate-details", method: :post

  describe "GET /opt-out/certificate-details" do
    let(:session) { { opt_out_owner: "yes", opt_out_name: "Testy McTestFace" } }

    before do
      get "/opt-out/certificate-details", {}, { "rack.session" => { email_address: "test@email.com", **session } }
    end

    it "returns status 200" do
      expect(last_response.status).to eq(200)
    end

    it "displays the title as expected" do
      expect(last_response.body).to have_css("h1", text: "Which property would you like to opt out?")
    end

    include_examples "opt-out layout"

    it "has the label and input for the name" do
      expect(last_response.body).to have_css("label#certificate-number-label", text: "Certificate number")
      expect(last_response.body).to have_field("certificate-number", type: "text", count: 1)
    end

    it "has the correct Continue button" do
      expect(last_response.body).to have_button("Continue", type: "submit")
    end

    context "when the user skipped over the eligibility questions" do
      let(:session) { { opt_out_name: "Testy McTestFace" } }

      it "returns status 302" do
        expect(last_response.status).to eq(302)
      end

      it "redirects to the start page" do
        expect(last_response.location).to include("/opt-out")
      end
    end

    context "when the user was not eligible" do
      let(:session) { { opt_out_owner: "no", opt_out_occupant: "no", opt_out_name: "Testy McTestFace" } }

      it "returns status 302" do
        expect(last_response.status).to eq(302)
      end

      it "redirects to ineligible page" do
        expect(last_response.location).to include("/opt-out/ineligible")
      end
    end

    context "when the user skipped over the name step" do
      let(:session) { { opt_out_owner: "no", opt_out_occupant: "yes" } }

      it "returns status 302" do
        expect(last_response.status).to eq(302)
      end

      it "redirects to ineligible page" do
        expect(last_response.location).to include("/opt-out/name")
      end
    end

    context "when there is already a session" do
      let(:session) do
        {
          opt_out_name: "Testy McTestFace",
          opt_out_owner: "yes",
          opt_out_certificate_number: "1234-4567-1234-4567-1234",
          opt_out_address_line1: "123 Fake Street",
          opt_out_address_line2: "",
          opt_out_address_town: "London",
          opt_out_address_postcode: "TE57 1NG",
        }
      end

      it "is pre filled with the correct certificate number value" do
        expect(last_response.body).to have_field "Certificate number", with: "1234-4567-1234-4567-1234", name: "certificate_number"
      end

      it "is pre filled with the correct address line 1 value" do
        expect(last_response.body).to have_field "Address line 1", with: "123 Fake Street", name: "address_line1"
      end

      it "is pre filled with the correct address line 2 value" do
        expect(last_response.body).to have_field "Address line 2 (optional)", with: "", name: "address_line2"
      end

      it "is pre filled with the correct town value" do
        expect(last_response.body).to have_field "Town or city (optional)", with: "London", name: "address_town"
      end

      it "is pre filled with the correct postcode value" do
        expect(last_response.body).to have_field "Postcode", with: "TE57 1NG", name: "address_postcode"
      end
    end
  end

  describe "POST /opt-out/certificate-details" do
    let(:response) { post "/opt-out/certificate-details", params, { "rack.session" => { email_address: "test@email.com" } } }

    context "when all required inputs are provided" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "5 Bob Street",
          address_line2: "Test Grove",
          address_town: "Testerton",
          address_postcode: "TE57 1NG",
        }
      end

      it "returns status 302" do
        expect(response.status).to eq(302)
      end

      it "redirects to the certificate-details page" do
        expect(response.location).to include("/opt-out/check-your-answers")
      end

      it "saves the certificate number in the session" do
        response
        expect(last_request.env["rack.session"]["opt_out_certificate_number"]).to eq "0000-0000-0000-0000-0000"
      end

      it "saves the address line 1 in the session" do
        response
        expect(last_request.env["rack.session"]["opt_out_address_line1"]).to eq "5 Bob Street"
      end

      it "saves the address line 2 in the session" do
        response
        expect(last_request.env["rack.session"]["opt_out_address_line2"]).to eq "Test Grove"
      end

      it "saves the town in the session" do
        response
        expect(last_request.env["rack.session"]["opt_out_address_town"]).to eq "Testerton"
      end

      it "saves the postcode in the session" do
        response
        expect(last_request.env["rack.session"]["opt_out_address_postcode"]).to eq "TE57 1NG"
      end
    end

    context "when the input is empty" do
      let(:params) do
        {
          certificate_number: "",
          address_line1: "",
          address_line2: "",
          address_town: "",
          address_postcode: "",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the certificate number error" do
        expect(response.body).to have_css("p#certificate-number-error", text: /Enter a valid certificate number/)
      end

      it "display the address line 1 error" do
        expect(response.body).to have_css("p#address-line1-error", text: /Enter the first line of your address/)
      end

      it "display the postcode error" do
        expect(response.body).to have_css("p#address-postcode-error", text: /Enter a valid postcode/)
      end
    end

    context "when the certificate number is not valid" do
      let(:params) do
        {
          certificate_number: "TEST ERROR",
          address_line1: "5 Bob Street",
          address_line2: "Test Grove",
          address_town: "Testerton",
          address_postcode: "TE57 1NG",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(response.body).to have_css("p#certificate-number-error", text: /Enter a valid certificate number/)
      end
    end

    context "when the postcode is not valid" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "5 Bob Street",
          address_line2: "Test Grove",
          address_town: "Testerton",
          address_postcode: "BOB",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(response.body).to have_css("p#address-postcode-error", text: /Enter a valid postcode/)
      end
    end

    context "when address line 1 is longer than 255 characters" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "256chars" * 32,
          address_line2: "Test Grove",
          address_town: "Testerton",
          address_postcode: "TE57 1NG",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(response.body).to have_css("p#address-line1-error", text: /Address line 1 must be 255 characters or less/)
      end
    end

    context "when address line 2 is longer than 255 characters" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "5 Bob Street",
          address_line2: "256chars" * 32,
          address_town: "Testerton",
          address_postcode: "TE57 1NG",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(response.body).to have_css("p#address-line2-error", text: /Address line 2 must be 255 characters or less/)
      end
    end

    context "when town or city is longer than 255 characters" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "5 bob street",
          address_line2: "test grove",
          address_town: "256chars" * 32,
          address_postcode: "te57 1ng",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "display the selection error" do
        expect(response.body).to have_css("p#address-town-error", text: /Town or city must be 255 characters or less/)
      end
    end

    context "when the text fields have tags present" do
      let(:params) do
        {
          certificate_number: "0000-0000-0000-0000-0000",
          address_line1: "<img src=x onerror=alert(1)1 Some Street",
          address_line2: "<h1>Heading</h1>Summer Grove",
          address_town: "<script>console.log('hello')</script>Large Town",
          address_postcode: "TE57 1NG",
        }
      end

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the error summary" do
        expect(response.body).to have_css("div.govuk-error-summary")
      end

      it "displays the errors" do
        expect(response.body).to have_css("p#address-line1-error", text: /Invalid text/)
        expect(response.body).to have_css("p#address-line2-error", text: /Invalid text/)
        expect(response.body).to have_css("p#address-town-error", text: /Invalid text/)
      end
    end
  end
end
