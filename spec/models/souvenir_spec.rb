require "rails_helper"

RSpec.describe Souvenir, type: :model do
  describe "バリデーション" do
    subject(:souvenir) { build(:souvenir) }

    context "名前が未入力の場合" do
      before { souvenir.name = nil }

      it "有効である" do
        expect(souvenir).to be_valid
      end
    end

    context "trip_recipientが存在しない場合" do
      before { souvenir.trip_recipient = nil }

      it "無効である" do
        expect(souvenir).to be_invalid
      end
    end
  end

  describe "デフォルト値" do
    it "purchasedがfalseである" do
      expect(described_class.new.purchased).to be false
    end
  end
end
