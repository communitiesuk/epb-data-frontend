# frozen_string_literal: true

describe "Acceptance::Jwks", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /jwks" do
    it "returns status 200" do
      get "/jwks"

      expect(last_response.status).to eq 200
      expect(last_response.headers["Content-Type"]).to eq("application/json")

      # Calculate manually encoded modulus string
      public_key_pem = JSON.parse(ENV["ONELOGIN_TLS_KEYS"])["public_key"]
      modulus = OpenSSL::PKey::RSA.new(public_key_pem).n
      bytes = modulus.to_s(16)
      bytes = "0#{bytes}" if bytes.length.odd? # Ensure even-length hex string
      binary = [bytes].pack("H*")
      expected_n = Base64.urlsafe_encode64(binary).delete("=")

      expect(JSON.parse(last_response.body)).to match(
        "keys" => [{
          "e" => "AQAB",
          "kid" => "355a5c3d-7a21-4e1e-8ab9-aa14c33d83fb",
          "kty" => "RSA",
          "use" => "sig",
          "n" => expected_n,
        }],
      )
    end
  end
end
