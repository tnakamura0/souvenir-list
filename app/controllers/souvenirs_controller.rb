class SouvenirsController < ApplicationController
  before_action :set_trip_recipient
  before_action :set_souvenir, only: %i[update destroy]

  def create
    # DBレベルでnilが許容されているので、コントローラーで入力を確認する
    if souvenir_params[:name].blank?
      redirect_to trip_path(@trip), alert: t(".require_input_name"), status: :see_other
      return
    end

    @souvenir = @trip_recipient.souvenirs.build(souvenir_params)
    if @souvenir.save
      redirect_to trip_path(@trip), notice: t(".success"), status: :see_other
    else
      redirect_to trip_path(@trip), alert: t(".failure"), status: :see_other
    end
  end

  def update
    # updateアクションはcreateアクションとは違って、お土産名だけでなく購入状況の更新にも使う
    # そのため、名前のパラメータが送信されていること（名前を更新するリクエストであること）も確認する
    if souvenir_params.key?(:name) && souvenir_params[:name].blank?
      redirect_to trip_path(@trip), alert: t(".require_input_name"), status: :see_other
      return
    end

    if @souvenir.update(souvenir_params)
      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to trip_path(@trip), status: :see_other }
      end
    else
      redirect_to trip_path(@trip), alert: t(".failure"), status: :see_other
    end
  end

  def destroy
    success =
      if @trip_recipient.souvenirs.count == 1
        # 最後の1件のお土産は削除せず初期状態に戻す
        @souvenir.update(name: nil, purchased: false)
      else
        @souvenir.destroy!
      end
    if success
      redirect_to trip_path(@trip), notice: t(".success"), status: :see_other
    else
      redirect_to trip_path(@trip), alert: t(".failure"), status: :see_other
    end
  end

  private

  def set_trip_recipient
    @trip = current_user.trips.find(params[:trip_id])
    @trip_recipient = @trip.trip_recipients.find(params[:trip_recipient_id])
  end

  def set_souvenir
    @souvenir = @trip_recipient.souvenirs.find(params[:id])
  end

  def souvenir_params
    params.require(:souvenir).permit(:name, :purchased)
  end
end
