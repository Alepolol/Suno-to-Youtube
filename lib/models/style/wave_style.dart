/// The look of the animated sound wave along the bottom.
enum WaveStyle {
  classic('Classic'),
  line('Line'),
  led('LED'),
  peaks('Peaks'),
  bars('Equaliser'),
  skyline('Skyline');

  const WaveStyle(this.label);
  final String label;
}
