describe UseCase::GetUserId do
  let(:user_credentials_gateway) do
    instance_double(Gateway::UserCredentialsGateway)
  end

  let(:use_case) do
    described_class.new(user_credentials_gateway:)
  end

  context "when the user exists" do
    let(:user_id) { "mock-user-id" }

    before do
      allow(user_credentials_gateway).to receive(:get_user).and_return(user_id)
      allow(user_credentials_gateway).to receive(:insert_user)
      allow(user_credentials_gateway).to receive(:update_user_email)
      use_case.execute(one_login_sub: "one-sub", email: "test@email.com")
    end

    it "returns the user_id" do
      expect(use_case.execute(one_login_sub: "one-sub", email: "test@email.com")).to eq(user_id)
    end

    it "calls get_user on the gateway" do
      expect(user_credentials_gateway).to have_received(:get_user).with("one-sub").exactly(:once)
    end

    it "does not call insert_user on the gateway" do
      expect(user_credentials_gateway).not_to have_received(:insert_user)
    end

    it "calls update_user_email on the gateway" do
      expect(user_credentials_gateway).to have_received(:update_user_email).with(user_id:, email: "test@email.com").exactly(:once)
    end
  end

  context "when the user does not exist" do
    before do
      allow(user_credentials_gateway).to receive_messages(
        get_user: nil,
        insert_user: "new-user-id",
      )
      allow(user_credentials_gateway).to receive(:update_user_email)
      use_case.execute(one_login_sub: "another-sub", email: "test@email.com")
    end

    it "returns the user_id" do
      expect(use_case.execute(one_login_sub: "another-sub", email: "test@email.com")).to eq("new-user-id")
    end

    it "calls get_user on the gateway" do
      expect(user_credentials_gateway).to have_received(:get_user).with("another-sub").exactly(:once)
    end

    it "inserts an user" do
      expect(user_credentials_gateway).to have_received(:insert_user).with(email: "test@email.com", one_login_sub: "another-sub").exactly(:once)
    end

    it "does not call update_user_email on the gateway" do
      expect(user_credentials_gateway).not_to have_received(:update_user_email)
    end
  end

  context "when the user is deleted between the get and update" do
    let(:user_id) { "mock-user-id" }

    before do
      allow(user_credentials_gateway).to receive_messages(
        insert_user: "new-user-id",
        get_user: user_id,
      )
      allow(user_credentials_gateway).to receive(:update_user_email).and_raise(Aws::DynamoDB::Errors::ConditionalCheckFailedException.new(nil, ""))
      use_case.execute(one_login_sub: "another-sub", email: "test@email.com")
    end

    it "returns the user_id" do
      expect(use_case.execute(one_login_sub: "another-sub", email: "test@email.com")).to eq("new-user-id")
    end

    it "calls get_user on the gateway" do
      expect(user_credentials_gateway).to have_received(:get_user).with("another-sub").exactly(:once)
    end

    it "inserts an user" do
      expect(user_credentials_gateway).to have_received(:insert_user).with(email: "test@email.com", one_login_sub: "another-sub").exactly(:once)
    end

    it "calls update_user_email on the gateway" do
      expect(user_credentials_gateway).to have_received(:update_user_email).once
    end
  end
end
