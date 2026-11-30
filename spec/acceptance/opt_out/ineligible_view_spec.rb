# frozen_string_literal: true

describe "Acceptance::OptOutIncorrectEpc", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out/ineligible" do
    context "when owner and occupant is no" do
      let(:response) { get "/opt-out/ineligible", {}, { "rack.session" => { opt_out_owner: "no", opt_out_occupant: "no" } } }

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      context "when the page is rendered" do
        it "has the correct title" do
          expect(response.body).to have_css("h1", text: "You are not eligible to opt out")
        end

        it "has the correct text" do
          expect(response.body).to have_css("p", text: "You must own or live in the property to opt-out an EPC.")
        end
      end
    end

    context "when owner is yes" do
      let(:response) { get "/opt-out/ineligible", {}, { "rack.session" => { opt_out_owner: "yes" } } }

      it "returns status 302" do
        expect(response.status).to eq 302
      end

      it "completes POST and redirects to opt-out start page" do
        expect(response.location).to eq "http://example.org/opt-out"
      end
    end

    context "when occupant is yes" do
      let(:response) { get "/opt-out/ineligible", {}, { "rack.session" => { opt_out_owner: "no", opt_out_occupant: "yes" } } }

      it "returns status 302" do
        expect(response.status).to eq 302
      end

      it "completes POST and redirects to opt-out start page" do
        expect(response.location).to eq "http://example.org/opt-out"
      end
    end

    context "when there is no session data" do
      let(:response) { get "/opt-out/ineligible" }

      it "returns status 302" do
        expect(response.status).to eq 302
      end

      it "completes POST and redirects to opt-out start page" do
        expect(response.location).to eq "http://example.org/opt-out"
      end
    end
  end
end
