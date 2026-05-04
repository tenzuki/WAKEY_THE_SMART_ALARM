const List<String> wakeUpQuotes = [
  '"The early bird catches the worm."',
  '"Rise up, start fresh, see the bright opportunity in each new day."',
  '"Every morning is a chance at a new day."',
  '"Opportunities are like sunrises. If you wait too long, you miss them."',
  '"Your future is created by what you do today, not tomorrow."',
  '"Wake up with determination. Go to bed with satisfaction."',
  '"Great things never come from comfort zones."',
  '"Success is not delivered to your door. Go get it."',
  '"The secret to getting ahead is getting started."',
  '"Don\'t watch the clock; do what it does. Keep going."',
  '"Discipline is the bridge between goals and accomplishment."',
  '"You\'ve got to get up every morning with determination to go to bed with satisfaction."',
  '"Morning is an important time of day — it can ruin your whole morning."',
  '"Be willing to be a beginner every single morning."',
  '"A year from now you may wish you had started today."',
  '"It\'s not about having time. It\'s about making time."',
  '"The difference between who you are and who you want to be is what you do."',
  '"Push yourself because no one else is going to do it for you."',
  '"Small steps in the right direction can turn out to be the biggest step of your life."',
  '"Champions are made from something deep inside — a desire, a dream, a vision."',
];

String dailyQuote() {
  final index = DateTime.now().day % wakeUpQuotes.length;
  return wakeUpQuotes[index];
}
