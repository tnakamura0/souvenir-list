require "rails_helper"

RSpec.describe "Souvenirs", type: :request do
  let(:user) { create(:user) }
  let(:trip) { create(:trip, user:) }
  let(:recipient) { create(:recipient, user:) }
  let!(:trip_recipient) { create(:trip_recipient, trip:, recipient:) }

  let(:other_user) { create(:user) }
  let(:other_trip) { create(:trip, user: other_user) }
  let(:other_recipient) { create(:recipient, user: other_user) }
  let(:other_trip_recipient) { create(:trip_recipient, trip: other_trip, recipient: other_recipient) }
  let(:other_souvenir) { create(:souvenir, :purchased, trip_recipient: other_trip_recipient) }

  describe "POST /trips/:trip_id/trip_recipients/:trip_recipient_id/souvenirs" do
    context "ログインしている場合" do
      before do
        login_as(user)
      end

      it "お土産を新規登録できる" do
        expect {
          post trip_trip_recipient_souvenirs_path(trip, trip_recipient), params: {
            souvenir: attributes_for(:souvenir)
          }
        }.to change(Souvenir, :count).by(1)

        souvenir = trip_recipient.souvenirs.last

        expect(souvenir.name).to eq("東京ばな奈")
        expect(souvenir.purchased).to be false
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(trip_path(trip))
        expect(flash[:notice]).to eq("お土産を登録しました")
      end

      it "同じ相手に複数のお土産を登録できる" do
        existing_souvenir = create(:souvenir, trip_recipient:, name: "東京ばな奈")

        expect {
          post trip_trip_recipient_souvenirs_path(trip, trip_recipient), params: {
            souvenir: { name: "芝神明もち" }
          }
        }.to change(Souvenir, :count).by(1)

        expect(trip_recipient.souvenirs.reload.pluck(:name)).to contain_exactly(existing_souvenir.name, "芝神明もち")

        expect(response).to redirect_to(trip_path(trip))
      end

      it "名前が未入力のお土産を登録できない" do
        expect {
          post trip_trip_recipient_souvenirs_path(trip, trip_recipient), params: {
            souvenir: { name: "" }
          }
        }.not_to change(Souvenir, :count)

        expect(response).to redirect_to trip_path(trip)
        expect(flash[:alert]).to eq("お土産名を入力してください")
      end

      it "他のユーザーのお土産を登録できない" do
        expect {
          post trip_trip_recipient_souvenirs_path(other_trip, other_trip_recipient), params: {
            souvenir: attributes_for(:souvenir)
          }
        }.not_to change(Souvenir, :count)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "ログインしていない場合" do
      it "ログイン画面へリダイレクトする" do
        expect {
          post trip_trip_recipient_souvenirs_path(trip, trip_recipient), params: {
            souvenir: attributes_for(:souvenir)
          }
        }.not_to change(Souvenir, :count)

        expect(response).to redirect_to(login_path)
        expect(flash[:alert]).to eq("ログインしてください")
      end
    end
  end

  describe "PATCH /trips/:trip_id/trip_recipients/:trip_recipient_id/souvenirs/:id" do
    let!(:souvenir) { create(:souvenir, trip_recipient:) }

    context "ログインしている場合" do
      before do
        login_as(user)
      end

      it "お土産の名前を更新できる" do
        patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
          souvenir: { name: "更新後のお土産名" }
        }

        expect(souvenir.reload.name).to eq("更新後のお土産名")
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to trip_path(trip)
      end

      it "お土産の名前を空欄に更新できない" do
        expect {
          patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
            souvenir: { name: "" }
          }
        }.not_to(change { souvenir.reload.name })

        expect(response).to redirect_to(trip_path(trip))
        expect(flash[:alert]).to eq("お土産名を入力してください")
      end

      it "未購入から購入済みに更新できる" do
        expect {
          patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
            souvenir: { purchased: true }
          }
        }.to change { souvenir.reload.purchased }.from(false).to(true)

        expect(response).to redirect_to(trip_path(trip))
      end

      context "名前未設定のお土産の場合" do
        let!(:souvenir) do
          create(:souvenir, trip_recipient:, name: nil, purchased: false)
        end

        it "購入チェックできる" do
          expect {
            patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
              souvenir: { purchased: true }
            }
          }.to change { souvenir.reload.purchased }.from(false).to(true)

          expect(souvenir.reload.name).to be_nil
          expect(response).to redirect_to(trip_path(trip))
        end
      end

      context "購入済みのお土産の場合" do
        let!(:souvenir) { create(:souvenir, :purchased, trip_recipient:) }

        it "購入済みから未購入に更新できる" do
          expect {
            patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
              souvenir: { purchased: false }
            }
          }.to change { souvenir.reload.purchased }.from(true).to(false)

          expect(response).to redirect_to(trip_path(trip))
        end
      end

      it "他のユーザーのお土産の購入状況は更新できない" do
        expect {
          patch trip_trip_recipient_souvenir_path(other_trip, other_trip_recipient, other_souvenir), params: {
            souvenir: { name: "更新後のお土産名", purchased: false }
          }
        }.not_to(change { other_souvenir.reload.attributes })

        expect(response).to have_http_status(:not_found)
      end
    end

    context "ログインしていない場合" do
      it "ログイン画面へリダイレクトする" do
        expect {
          patch trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir), params: {
            souvenir: { name: "更新後のお土産名" }
          }
        }.not_to(change { souvenir.reload.name })

        expect(response).to redirect_to(login_path)
        expect(flash[:alert]).to eq("ログインしてください")
      end
    end
  end

  describe "DELETE /trips/:trip_id/trip_recipients/:trip_recipient_id/souvenirs/:id" do
    let!(:souvenir) { create(:souvenir, :purchased, trip_recipient:) }

    context "ログインしている場合" do
      before do
        login_as(user)
      end

      context "お土産が複数ある場合" do
        let!(:another_souvenir) { create(:souvenir, trip_recipient:) }

        it "対象のお土産のみ削除できる" do
          expect {
            delete trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir)
          }.to change {
            Souvenir.exists?(souvenir.id)
          }.from(true).to(false)

          expect(Souvenir.exists?(another_souvenir.id)).to be true
          expect(TripRecipient.exists?(trip_recipient.id)).to be true
          expect(response).to have_http_status(:see_other)
          expect(response).to redirect_to trip_path(trip)
          expect(flash[:notice]).to eq("お土産を削除しました")
        end
      end

      context "お土産が1つしかない場合" do
        it "レコードを削除せずに初期状態に戻す" do
          expect {
            delete trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir)
          }.not_to change(Souvenir, :count)

          souvenir.reload

          expect(souvenir.name).to be_nil
          expect(souvenir.purchased).to be false
          expect(TripRecipient.exists?(trip_recipient.id)).to be true
          expect(response).to have_http_status(:see_other)
          expect(response).to redirect_to(trip_path(trip))
          expect(flash[:notice]).to eq("お土産を削除しました")
        end
      end

      it "他のユーザーのお土産は削除（初期化）できない" do
        expect {
          delete trip_trip_recipient_souvenir_path(other_trip, other_trip_recipient, other_souvenir)
        }.not_to(change { other_souvenir.reload.attributes })

        expect(response).to have_http_status(:not_found)
      end
    end

    context "ログインしていない場合" do
      it "ログイン画面へリダイレクトする" do
        expect {
          delete trip_trip_recipient_souvenir_path(trip, trip_recipient, souvenir)
        }.not_to(change { souvenir.reload.attributes })

        expect(response).to redirect_to(login_path)
        expect(flash[:alert]).to eq("ログインしてください")
      end
    end
  end
end
