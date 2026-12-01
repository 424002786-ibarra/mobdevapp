import 'book.dart';
import 'library.dart';

/// Short original sample books so the reader works without any downloads.
List<Book> buildSampleBooks() {
  const c = Library.coverColors;
  return [
    Book(
      title: 'The Lantern Keeper',
      author: 'Mara Ellison',
      color: c[0],
      chapters: const [
        Chapter(
          title: 'Chapter 1',
          body: """
Every evening at dusk, Ilse climbed the two hundred and twelve steps to the top of the old lighthouse and lit the lantern by hand. The town had offered her an electric switch years ago, but she had politely declined. She liked the ritual: the match, the hiss of the wick, the slow bloom of gold across the water.

Tonight the sea was unusually still. Gulls drifted on the dark swells like scraps of paper, and far out on the horizon a single boat sat motionless, as though it were waiting for something. Ilse watched it for a long while before she realised it had no lights of its own.

She set down her match and reached for the brass telescope her grandfather had left her. Through the glass she could make out a small wooden skiff, and in it, a figure holding up a lantern of its own. The flame was blue.
""",
        ),
        Chapter(
          title: 'Chapter 2',
          body: """
By morning the skiff had drifted into the harbour, empty. The blue lantern lay in the bottom of the boat, still burning, though it had no oil that Ilse could find. Whoever had carried it had vanished without leaving so much as a footprint on the wet planks.

The harbour master wanted to hand the lantern over to the museum. Ilse asked him to wait a day. She carried it up the steps herself, one hand shielding the flame, and set it beside her own light. The two fires leaned toward each other like old friends.

That night, for the first time in forty years, the lighthouse beam turned a pale shade of blue, and from somewhere beyond the horizon, something answered.
""",
        ),
        Chapter(
          title: 'Chapter 3',
          body: """
The answer came as a low hum that rose through the stones of the tower. Ilse felt it in her teeth, in the rungs of the ladder, in the glass of the lamp room. It was not frightening. It sounded, strangely, like a greeting.

She wrote everything in her logbook, as her grandfather had taught her: the time, the tide, the colour of the sky. Under the entry she added a single line of her own. Whatever is out there, she wrote, it is not lost. It is looking for the way home, and I am the one who keeps the light.
""",
        ),
      ],
    ),
    Book(
      title: 'Quiet Mornings',
      author: 'Jonas Reed',
      color: c[1],
      chapters: const [
        Chapter(
          title: 'Chapter 1: The First Hour',
          body: """
The first hour of the day belongs to you, if you are willing to claim it. Before the messages arrive and the world begins to ask things of you, there is a narrow window of quiet. Most people spend it reaching for a screen. This book is about spending it differently.

You do not need a perfect routine. You need a small, repeatable act that tells your mind the day has begun on your terms: a glass of water by the window, five slow breaths, a page of a book you actually love.

Start smaller than feels useful. Two minutes is enough. The goal is not productivity but presence, and presence grows from repetition far more than from effort.
""",
        ),
        Chapter(
          title: 'Chapter 2: Reading Slowly',
          body: """
Reading slowly is a skill that has gone out of fashion. We skim, we scroll, we collect highlights we never revisit. Yet the books that change us tend to be the ones we let linger, the ones we read a few pages at a time and carry around in our heads all day.

Try reading one chapter each morning and nothing more. Notice the sentences that make you pause. Notice where your attention drifts, and gently bring it back. In a few weeks you may find that a single chapter holds more than a whole evening of scrolling ever did.
""",
        ),
      ],
    ),
    Book(
      title: 'A Short Guide to Reading Well',
      author: 'EbookConnect Team',
      color: c[2],
      chapters: const [
        Chapter(
          title: 'Using the Reader',
          body: """
Welcome to EbookConnect. Swipe left or right to turn pages, or use the arrows at the bottom of the screen. The slider lets you jump anywhere in the book, and the page counter shows where you are.

Tap the Aa icon to change the font, text size, line spacing, brightness and page colour. Turn on dark mode for reading at night. Your settings apply instantly.

Tap the list icon to see the chapters, the magnifier to search for a word, and the bookmark to save your place. Long-press any text to select it and copy it.
""",
        ),
        Chapter(
          title: 'Adding Your Own Books',
          body: """
Press the blue button at the top of the bookshelf to add a book. Give it a title and an author, then paste the text you would like to read. EbookConnect splits it into pages automatically.

Your progress is remembered while the app is open, so you can close a book and come back to the same page later.
""",
        ),
      ],
    ),
    Book(
      title: 'Field Notes from the Coast',
      author: 'Amara Quinn',
      color: c[3],
      chapters: const [
        Chapter(
          title: 'Low Tide',
          body: """
At low tide the beach gives up its secrets. Shells arranged like punctuation marks, the ribbed sand left by the retreating water, a crab backing into a hollow with all the dignity of a retired general. I walk slowly here, because hurrying means missing it.

The tide pools are small worlds with their own weather. A sea anemone opens and closes in the shallows. Hermit crabs hold brief, furious meetings. Everything is in motion, yet nothing seems rushed.
""",
        ),
        Chapter(
          title: 'High Tide',
          body: """
By afternoon the sea has reclaimed the beach and the rocks are islands again. From the cliff path the water looks like hammered silver, and the gulls ride the wind without once moving their wings.

I keep a notebook in my coat pocket and write down only what I see: the colour of the light, the direction of the wind, the first star over the headland. Months later the entries read like a map of days I would otherwise have forgotten.
""",
        ),
      ],
    ),
  ];
}
