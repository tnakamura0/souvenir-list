class SouvenirsController < ApplicationController
  before_action :set_trip_recipient
  before_action :set_souvenir, only: %i[update destroy]

  def create
    @souvenir = @trip_recipient.souvenirs.build(souvenir_params)
    if @souvenir.save
      redirect_to trip_path(@trip), notice: t(".success"), status: :see_other
    else
      redirect_to trip_path(@trip), alert: t(".failure"), status: :see_other
    end
  end

  def update
    if @souvenir.update(souvenir_params)
      redirect_to trip_path(@trip), status: :see_other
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
