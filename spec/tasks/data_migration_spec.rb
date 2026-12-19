require "rails_helper"
require "rake"

RSpec.describe "data_migration:migrate_souvenirs" do
  let(:task_name) { "data_migration:migrate_souvenirs" }
  let(:task) { Rake::Task[task_name] }

  before do
    unless Rake::Task.task_defined?(task_name)
      Rails.application.load_tasks
    end

    task.reenable
  end

  it "既存のお土産データを移行すること" do
    trip_recipient = create(
      :trip_recipient,
      souvenir_name: "東京ばな奈",
      purchased: true
    )

    expect {
      task.invoke
    }.to change(Souvenir, :count).by(1)

    souvenir = trip_recipient.souvenirs.first

    expect(souvenir.name).to eq("東京ばな奈")
    expect(souvenir.purchased).to be true
  end

  it "名前が未入力でも移行すること" do
    trip_recipient = create(
      :trip_recipient,
      souvenir_name: nil,
      purchased: false
    )

    task.invoke

    souvenir = trip_recipient.souvenirs.first

    expect(souvenir.name).to be_nil
    expect(souvenir.purchased).to be false
  end

  it "全ての既存レコードを移行すること" do
    trip_recipients = create_list(:trip_recipient, 3)

    expect {
      task.invoke
    }.to change(Souvenir, :count).by(3)

    trip_recipients.each do |trip_recipient|
      expect(trip_recipient.souvenirs.length).to eq(1)
    end
  end

  it "移行元のデータを変更しないこと" do
    trip_recipient = create(:trip_recipient)
    original_attributes = trip_recipient.attributes

    task.invoke

    expect(trip_recipient.reload.attributes)
      .to eq(original_attributes)
  end

  it "再実行しても重複登録されないこと" do
    create(:trip_recipient)

    task.invoke
    task.reenable

    expect {
      task.invoke
    }.not_to change(Souvenir, :count)
  end

  it "想定外のデータが存在する場合はロールバックすること" do
    first = create(:trip_recipient)
    second = create(
      :trip_recipient,
      souvenir_name: "東京ばな奈"
    )

    create(
      :souvenir,
      trip_recipient: second,
      name: "移行元と異なる名前"
    )

    expect {
      task.invoke
    }.to raise_error(RuntimeError, /移行先のデータが想定と異なります/)

    expect(first.souvenirs.reload).to be_empty
    expect(second.souvenirs.reload.length).to eq(1)
  end
end
