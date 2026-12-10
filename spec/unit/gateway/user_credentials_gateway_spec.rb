require "aws-sdk-dynamodb"

describe Gateway::UserCredentialsGateway do
  subject(:gateway) { described_class.new(dynamo_db_client:, kms_gateway:) }

  let(:kms_gateway) { instance_double(Gateway::KmsGateway) }

  let(:dynamo_db_client) do
    Aws::DynamoDB::Client.new(
      stub_responses: true,
    )
  end

  let(:user_id) { "e40c46c3-4636-4a8a-abd7-be72e1a525f6" }
  let(:sub_id) { "mock-sub-id" }
  let(:email) { "test@email.com" }
  let(:bearer) { "abcdefghijklmnopqrstuv" }
  let(:table_name_v2) { ENV.fetch("EPB_DATA_USER_CREDENTIAL_V2_TABLE_NAME", "test_users_table_v2") }
  let(:encrypted_email) { "encrypted-email" }
  let(:created_at) { "2026-07-26T11:45:30Z" }

  let(:profile_response) do
    {
      "UserId" => user_id,
      "Type" => "PROFILE",
      "Attributes" => {
        "CreatedAt" => created_at,
        "EmailAddress" => encrypted_email,
        "OptOut" => false,
      },
      "GSI1_PK" => "ONELOGIN##{sub_id}",
    }
  end

  let(:token_response) do
    {
      "UserId" => user_id,
      "Type" => "TOKEN##{bearer}",
      "Attributes" => {
        "CreatedAt" => created_at,
      },
      "GSI1_PK" => "TOKEN##{bearer}",
    }
  end

  describe "#insert_user" do
    context "when inserting a new user" do
      let(:frozen_time) { Time.utc(2026, 7, 26, 11, 45, 30) }

      before do
        Timecop.freeze(frozen_time)
        allow(SecureRandom).to receive_messages(
          uuid: user_id,
          alphanumeric: bearer,
        )
        allow(kms_gateway).to receive(:encrypt).with(email).and_return(encrypted_email)
      end

      it "inserts the user and returns the userId" do
        expect(gateway.insert_user(one_login_sub: sub_id, email: email)).to eq(user_id)

        api_requests = dynamo_db_client.api_requests
        transact_request = api_requests.find { |req| req[:operation_name] == :transact_write_items }
        transact_items = transact_request[:params][:transact_items]

        expect(transact_items.count).to eq(2)

        # Profile Row
        expect(transact_items[0][:put][:table_name]).to eq(table_name_v2)
        expect(transact_items[0][:put][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "PROFILE" },
          "GSI1_PK" => { s: "ONELOGIN##{sub_id}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "EmailAddress" => { s: encrypted_email },
            "OptOut" => { bool: false },
            "LastSignedInAt" => { s: created_at },
          } },
        })

        # Token Row
        expect(transact_items[1][:put][:table_name]).to eq(table_name_v2)
        expect(transact_items[1][:put][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "TOKEN##{bearer}" },
          "GSI1_PK" => { s: "TOKEN##{bearer}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "LastUsedAt" => { s: "" },
          } },
        })
      end

      it "encrypts the email using KmsGateway" do
        gateway.insert_user(one_login_sub: sub_id, email: email)
        expect(kms_gateway).to have_received(:encrypt).with(email).once
      end
    end
  end

  describe "#update_user_email" do
    before do
      allow(kms_gateway).to receive(:encrypt).with(email).and_return(encrypted_email)
    end

    context "when the user is missing the EmailAddress and OptOut information" do
      before do
        dynamo_db_client.stub_responses(:get_item, [
          {
            item: profile_response.merge(
              "Attributes" => {
                "CreatedAt" => created_at,
              },
            ),
          },
        ])
      end

      it "updates the email and optout in the user credentials table" do
        gateway.update_user_email(user_id: user_id, email: email)

        put_requests = dynamo_db_client.api_requests.select { |req| req[:operation_name] == :put_item }

        expect(put_requests.count).to eq(1)

        expect(put_requests[0][:params][:table_name]).to eq(table_name_v2)
        expect(put_requests[0][:params][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "PROFILE" },
          "GSI1_PK" => { s: "ONELOGIN##{sub_id}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "EmailAddress" => { s: encrypted_email },
            "OptOut" => { bool: false },
            "LastSignedInAt" => { s: Time.now.iso8601 },
          } },
        })
      end
    end

    context "with a created at date that is not ISO8601" do
      before do
        dynamo_db_client.stub_responses(:get_item, [
          {
            item: profile_response.merge(
              "Attributes" => {
                "CreatedAt" => Time.parse(created_at).to_s,
              },
            ),
          },
        ])
      end

      it "upgrades the created at timestamp if not in an iso format" do
        gateway.update_user_email(user_id: user_id, email: email)

        put_requests = dynamo_db_client.api_requests.select { |req| req[:operation_name] == :put_item }

        expect(put_requests[0][:params][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "PROFILE" },
          "GSI1_PK" => { s: "ONELOGIN##{sub_id}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "EmailAddress" => { s: encrypted_email },
            "OptOut" => { bool: false },
            "LastSignedInAt" => { s: Time.now.iso8601 },
          } },
        })
      end
    end
  end

  describe "#get_user" do
    context "when getting an existing user" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [
            {
              "UserId" => user_id,
              "GSI1_PK" => "ONELOGIN##{sub_id}",
            },
          ],
          count: 1,
        })
      end

      it "returns the UserId" do
        expect(gateway.get_user(sub_id)).to eq(user_id)

        query_request = dynamo_db_client.api_requests.find { |req| req[:operation_name] == :query }
        expect(query_request[:params][:key_condition_expression]).to eq("GSI1_PK = :sub")
      end
    end

    context "when the user does not exist" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [],
          count: 0,
        })
      end

      it "returns nil" do
        expect(gateway.get_user("missing-sub-id")).to be_nil
      end
    end

    context "when the OneLoginSub is in multiple results" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [
            profile_response,
            profile_response.merge(
              {
                "UserId" => "another-user-id",

              },
            ),
          ],
          count: 2,
        })
      end

      it "returns the first UserId" do
        expect(gateway.get_user(sub_id)).to eq(user_id)
      end
    end
  end

  describe "#get_user_tokens" do
    context "when getting tokens" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [
            token_response,
            token_response.merge(
              {
                "UserId" => user_id,
                "Type" => "TOKEN#token2",
                "Attributes" => {
                  "CreatedAt" => created_at,
                },
                "GSI1_PK" => "TOKEN#token2",
              },
            ),
          ],
          count: 1,
        })
      end

      it "returns the BearerToken" do
        result = gateway.get_user_tokens(user_id)
        expect(result.count).to eq(2)

        expect(result[0]).to eq(bearer)
        expect(result[1]).to eq("token2")
      end
    end

    context "when the token is missing" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [],
          count: 0,
        })
      end

      it "raises Errors::BearerTokenMissing if the token is missing" do
        expect(gateway.get_user_tokens(user_id)).to eq []
      end
    end
  end

  describe "#add_bearer_token" do
    let(:frozen_time) { Time.utc(2026, 7, 26, 11, 45, 30) }

    before do
      Timecop.freeze(frozen_time)
      allow(SecureRandom).to receive(:alphanumeric).with(22).and_return(bearer)
    end

    it "adds a new bearer token row" do
      gateway.add_bearer_token(user_id:)

      expect(dynamo_db_client.api_requests.pluck(:operation_name, :params)).to include(
        [:transact_write_items,
         { transact_items:
           [{ condition_check:
              { table_name: "test_users_v2_table",
                key: { "UserId" => { m: { "user_id" => { s: user_id } } }, "Type" => { s: "PROFILE" } },
                condition_expression: "attribute_exists(UserId)" } },
            { put:
              { table_name: "test_users_v2_table",
                item:
                { "UserId" => { m: { "user_id" => { s: user_id } } },
                  "Type" => { s: "TOKEN##{bearer}" },
                  "GSI1_PK" => { s: "TOKEN##{bearer}" },
                  "Attributes" => { m: { "CreatedAt" => { s: frozen_time.iso8601 }, "LastUsedAt" => { s: "" } } } } } }],
           client_request_token: a_kind_of(String) }],
      )
    end

    context "when the user profile is missing" do
      it "raises a user missing error" do
        dynamo_db_client.stub_responses(:transact_write_items, "TransactionCanceledException")

        expect {
          gateway.add_bearer_token(user_id:)
        }.to raise_error Errors::UserMissing
      end
    end
  end

  describe "#delete_bearer_token" do
    it "deletes the token row from DynamoDB" do
      gateway.delete_bearer_token(user_id: user_id, bearer_token: bearer)

      delete_requests = dynamo_db_client.api_requests.select { |req| req[:operation_name] == :delete_item }
      expect(delete_requests.count).to eq(1)

      expect(delete_requests[0][:params][:table_name]).to eq(table_name_v2)
      expect(delete_requests[0][:params][:key]).to eq({
        "UserId" => { s: user_id },
        "Type" => { s: "TOKEN##{bearer}" },
      })
    end
  end

  describe "#get_user_info" do
    context "when getting user info for an opted-out user" do
      before do
        dynamo_db_client.stub_responses(:query, items: [
          profile_response.merge(
            "Attributes" => {
              "CreatedAt" => created_at,
              "EmailAddress" => encrypted_email,
              "OptOut" => true,
            },
          ),
          token_response,
        ], count: 2)
      end

      it "returns the BearerToken and OptOut info" do
        expect(gateway.get_user_info(user_id)).to eq({ bearer_token: bearer, opt_out: true })
      end
    end

    context "when getting user info for a user missing opt-out value" do
      before do
        dynamo_db_client.stub_responses(:query, items: [
          profile_response.merge(
            "Attributes" => {
              "CreatedAt" => created_at,
              "EmailAddress" => encrypted_email,
            },
          ),
          token_response,
        ], count: 2)
      end

      it "returns the BearerToken and expected OptOut info" do
        expect(gateway.get_user_info(user_id)).to eq({ bearer_token: bearer, opt_out: false })
      end
    end

    context "when the user is missing" do
      before do
        dynamo_db_client.stub_responses(:query, {
          items: [],
          count: 0,
        })
      end

      it "raises Errors::UserMissing" do
        expect {
          gateway.get_user_info(user_id)
        }.to raise_error(Errors::UserMissing)
      end
    end

    context "when the passed user_id is nil" do
      it "raises Errors::UserMissing" do
        expect {
          gateway.get_user_info(nil)
        }.to raise_error(Errors::UserMissing)
      end
    end

    context "when the bearer token is missing" do
      before do
        dynamo_db_client.stub_responses(:query, items: [profile_response], count: 1)
      end

      it "raises Errors::BearerTokenMissing" do
        expect {
          gateway.get_user_info(user_id)
        }.to raise_error(Errors::BearerTokenMissing)
      end
    end
  end

  describe "#toggle_user_opt_out" do
    context "when toggling user opt-out value for an opted-out user" do
      before do
        dynamo_db_client.stub_responses(:get_item, [
          {
            item: profile_response.merge(
              "Attributes" => {
                "CreatedAt" => created_at,
                "EmailAddress" => encrypted_email,
                "OptOut" => true,
              },
            ),
          },
        ])
      end

      it "updates the user opt-out value with false" do
        gateway.toggle_user_opt_out(user_id)

        put_requests = dynamo_db_client.api_requests.select { |req| req[:operation_name] == :put_item }

        expect(put_requests.count).to eq(1)

        # New table
        expect(put_requests[0][:params][:table_name]).to eq(table_name_v2)
        expect(put_requests[0][:params][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "PROFILE" },
          "GSI1_PK" => { s: "ONELOGIN##{sub_id}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "EmailAddress" => { s: encrypted_email },
            "OptOut" => { bool: false },
          } },
        })
      end
    end

    context "when toggling user opt-out value for an opted-in user" do
      before do
        dynamo_db_client.stub_responses(:get_item, [
          {
            item: profile_response.merge(
              "Attributes" => {
                "CreatedAt" => created_at,
                "EmailAddress" => encrypted_email,
                "OptOut" => false,
              },
            ),
          },
        ])
      end

      it "updates the user opt-out value with true" do
        gateway.toggle_user_opt_out(user_id)

        put_requests = dynamo_db_client.api_requests.select { |req| req[:operation_name] == :put_item }

        expect(put_requests.count).to eq(1)
        expect(put_requests[0][:params][:table_name]).to eq(table_name_v2)
        expect(put_requests[0][:params][:item]).to eq({
          "UserId" => { s: user_id },
          "Type" => { s: "PROFILE" },
          "GSI1_PK" => { s: "ONELOGIN##{sub_id}" },
          "Attributes" => { m: {
            "CreatedAt" => { s: created_at },
            "EmailAddress" => { s: encrypted_email },
            "OptOut" => { bool: true },
          } },
        })
      end
    end
  end

  describe "#delete_user" do
    before do
      dynamo_db_client.stub_responses(:query, {
        items: [
          { "UserId" => user_id, "Type" => "PROFILE" },
          { "UserId" => user_id, "Type" => "TOKEN#01234" },
          { "UserId" => user_id, "Type" => "TOKEN#56789" },
        ],
      })
    end

    it "deletes the user" do
      gateway.delete_user(user_id)

      api_requests = dynamo_db_client.api_requests
      expect(api_requests.count).to eq(2)

      query_request = api_requests[0]
      expect(query_request[:params]).to eq({
        table_name: table_name_v2,
        key_condition_expression: "UserId = :pk",
        expression_attribute_values: { ":pk" => { s: user_id } },
      })

      transact_request = api_requests[1]
      expect(transact_request[:params][:transact_items]).to eq([
        {
          delete: {
            table_name: table_name_v2,
            key: { "UserId" => { s: user_id }, "Type" => { s: "PROFILE" } },
          },
        },
        {
          delete: {
            table_name: table_name_v2,
            key: { "UserId" => { s: user_id }, "Type" => { s: "TOKEN#01234" } },
          },
        },
        {
          delete: {
            table_name: table_name_v2,
            key: { "UserId" => { s: user_id }, "Type" => { s: "TOKEN#56789" } },
          },
        },
      ])
    end
  end
end
