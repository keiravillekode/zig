const std = @import("std");
const testing = std.testing;

const parallel_letter_frequency = @import("parallel_letter_frequency.zig");
const calculateFrequencies = parallel_letter_frequency.calculateFrequencies;
const Frequencies = parallel_letter_frequency.Frequencies;

const io = testing.io;

/// `text`, `count` times over.
fn repeat(comptime text: []const u8, comptime count: usize) []const u8 {
    const copies: [count][text.len]u8 = comptime @splat(text[0..text.len].*);
    return std.mem.sliceAsBytes(&copies);
}

fn calculateFrequenciesTestFn(allocator: std.mem.Allocator, texts: []const []const u8) anyerror!void {
    _ = try calculateFrequencies(allocator, io, texts);
}

test "no texts" {
    const texts = [_][]const u8{};
    const expected: Frequencies = @splat(0);
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "one text with one letter" {
    const texts = [_][]const u8{"a"};
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 1;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "one text with multiple letters" {
    const texts = [_][]const u8{"bbcccd"};
    var expected: Frequencies = @splat(0);
    expected['b' - 'a'] = 2;
    expected['c' - 'a'] = 3;
    expected['d' - 'a'] = 1;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "two texts with one letter" {
    const texts = [_][]const u8{ "e", "f" };
    var expected: Frequencies = @splat(0);
    expected['e' - 'a'] = 1;
    expected['f' - 'a'] = 1;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "two texts with multiple letters" {
    const texts = [_][]const u8{ "ggh", "hhi" };
    var expected: Frequencies = @splat(0);
    expected['g' - 'a'] = 2;
    expected['h' - 'a'] = 3;
    expected['i' - 'a'] = 1;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore letter casing" {
    const texts = [_][]const u8{ "m", "M" };
    var expected: Frequencies = @splat(0);
    expected['m' - 'a'] = 2;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore whitespace" {
    const texts = [_][]const u8{ "   ", "\t", "\r\n" };
    const expected: Frequencies = @splat(0);
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore punctuation" {
    const texts = [_][]const u8{ "!", "?", ";", ",", "." };
    const expected: Frequencies = @splat(0);
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore numbers" {
    const texts = [_][]const u8{ "1", "2", "3", "4", "5", "6", "7", "8", "9" };
    const expected: Frequencies = @splat(0);
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "combination of lower- and uppercase letters, punctuation and white space" {
    const texts = [_][]const u8{"There, peeping among the cloud-wrack above a dark tower high up in the mountains, Sam saw a white star twinkle for a while. The beauty of it smote his heart, as he looked up out of the forsaken land, and hope returned to him. For like a shaft, clear and cold, the thought pierced him that in the end, the shadow was only a small and passing thing: there was light and high beauty forever beyond its reach."};
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 32;
    expected['b' - 'a'] = 4;
    expected['c' - 'a'] = 6;
    expected['d' - 'a'] = 14;
    expected['e' - 'a'] = 37;
    expected['f' - 'a'] = 7;
    expected['g' - 'a'] = 8;
    expected['h' - 'a'] = 29;
    expected['i' - 'a'] = 19;
    expected['k' - 'a'] = 6;
    expected['l' - 'a'] = 12;
    expected['m' - 'a'] = 7;
    expected['n' - 'a'] = 19;
    expected['o' - 'a'] = 22;
    expected['p' - 'a'] = 7;
    expected['r' - 'a'] = 17;
    expected['s' - 'a'] = 16;
    expected['t' - 'a'] = 30;
    expected['u' - 'a'] = 9;
    expected['v' - 'a'] = 2;
    expected['w' - 'a'] = 9;
    expected['y' - 'a'] = 4;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "large texts" {
    const text_1 =
        \\I am a sick man.... I am a spiteful man. I am an unattractive man.
        \\I believe my liver is diseased. However, I know nothing at all about my disease, and do not
        \\know for certain what ails me. I don't consult a doctor for it,
        \\and never have, though I have a respect for medicine and doctors.
        \\Besides, I am extremely superstitious, sufficiently so to respect medicine,
        \\anyway (I am well-educated enough not to be superstitious, but I am superstitious).
        \\No, I refuse to consult a doctor from spite.
        \\That you probably will not understand. Well, I understand it, though.
        \\Of course, I can't explain who it is precisely that I am mortifying in this case by my spite:
        \\I am perfectly well aware that I cannot "pay out" the doctors by not consulting them;
        \\I know better than anyone that by all this I am only injuring myself and no one else.
        \\But still, if I don't consult a doctor it is from spite.
        \\My liver is bad, well - let it get worse!
        \\I have been going on like that for a long time - twenty years. Now I am forty.
        \\I used to be in the government service, but am no longer.
        \\I was a spiteful official. I was rude and took pleasure in being so.
        \\I did not take bribes, you see, so I was bound to find a recompense in that, at least.
        \\(A poor jest, but I will not scratch it out. I wrote it thinking it would sound very witty;
        \\but now that I have seen myself that I only wanted to show off in a despicable way -
        \\I will not scratch it out on purpose!) When petitioners used to come for
        \\information to the table at which I sat, I used to grind my teeth at them,
        \\and felt intense enjoyment when I succeeded in making anybody unhappy.
        \\I almost did succeed. For the most part they were all timid people - of course,
        \\they were petitioners. But of the uppish ones there was one officer in particular
        \\I could not endure. He simply would not be humble, and clanked his sword in a disgusting way.
        \\I carried on a feud with him for eighteen months over that sword. At last I got the better of him.
        \\He left off clanking it. That happened in my youth, though. But do you know,
        \\gentlemen, what was the chief point about my spite? Why, the whole point,
        \\the real sting of it lay in the fact that continually, even in the moment of the acutest spleen,
        \\I was inwardly conscious with shame that I was not only not a spiteful but not even an embittered man,
        \\that I was simply scaring sparrows at random and amusing myself by it.
        \\I might foam at the mouth, but bring me a doll to play with, give me a cup of tea with sugar in it,
        \\and maybe I should be appeased. I might even be genuinely touched,
        \\though probably I should grind my teeth at myself afterwards and lie awake at night with shame for
        \\months after. That was my way. I was lying when I said just now that I was a spiteful official.
        \\I was lying from spite. I was simply amusing myself with the petitioners and with the officer,
        \\and in reality I never could become spiteful. I was conscious every moment in myself of many,
        \\very many elements absolutely opposite to that. I felt them positively swarming in me,
        \\these opposite elements. I knew that they had been swarming in me all my life and craving some outlet from me,
        \\but I would not let them, would not let them, purposely would not let them come out.
        \\They tormented me till I was ashamed: they drove me to convulsions and - sickened me, at last,
        \\how they sickened me!
    ;
    const text_2 =
        \\Gentlemen, I am joking, and I know myself that my jokes are not brilliant
        \\,but you know one can take everything as a joke. I am, perhaps, jesting against the grain.
        \\Gentlemen, I am tormented by questions; answer them for me. You, for instance, want to cure men of their
        \\old habits and reform their will in accordance with science and good sense.
        \\But how do you know, not only that it is possible, but also that it is
        \\desirable to reform man in that way? And what leads you to the conclusion that man's
        \\inclinations need reforming? In short, how do you know that such a reformation will be a benefit to man?
        \\And to go to the root of the matter, why are you so positively convinced that not to act against
        \\his real normal interests guaranteed by the conclusions of reason and arithmetic is certainly always
        \\advantageous for man and must always be a law for mankind? So far, you know,
        \\this is only your supposition. It may be the law of logic, but not the law of humanity.
        \\You think, gentlemen, perhaps that I am mad? Allow me to defend myself. I agree that man
        \\is pre-eminently a creative animal, predestined to strive consciously for an object and to engage in engineering -
        \\that is, incessantly and eternally to make new roads, wherever
        \\they may lead. But the reason why he wants sometimes to go off at a tangent may just be that he is
        \\predestined to make the road, and perhaps, too, that however stupid the "direct"
        \\practical man may be, the thought sometimes will occur to him that the road almost always does lead
        \\somewhere, and that the destination it leads to is less important than the process
        \\of making it, and that the chief thing is to save the well-conducted child from despising engineering,
        \\and so giving way to the fatal idleness, which, as we all know,
        \\is the mother of all the vices. Man likes to make roads and to create, that is a fact beyond dispute.
        \\But why has he such a passionate love for destruction and chaos also?
        \\Tell me that! But on that point I want to say a couple of words myself. May it not be that he loves
        \\chaos and destruction (there can be no disputing that he does sometimes love it)
        \\because he is instinctively afraid of attaining his object and completing the edifice he is constructing?
        \\Who knows, perhaps he only loves that edifice from a distance, and is by no means
        \\in love with it at close quarters; perhaps he only loves building it and does not want to live in it,
        \\but will leave it, when completed, for the use of les animaux domestiques -
        \\such as the ants, the sheep, and so on. Now the ants have quite a different taste.
        \\They have a marvellous edifice of that pattern which endures for ever - the ant-heap.
        \\With the ant-heap the respectable race of ants began and with the ant-heap they will probably end,
        \\which does the greatest credit to their perseverance and good sense. But man is a frivolous and
        \\incongruous creature, and perhaps, like a chess player, loves the process of the game, not the end of it.
        \\And who knows (there is no saying with certainty), perhaps the only goal on earth
        \\to which mankind is striving lies in this incessant process of attaining, in other words,
        \\in life itself, and not in the thing to be attained, which must always be expressed as a formula,
        \\as positive as twice two makes four, and such positiveness is not life, gentlemen,
        \\but is the beginning of death.
    ;
    const text_3 =
        \\But these are all golden dreams. Oh, tell me, who was it first announced,
        \\who was it first proclaimed, that man only does nasty things because he does not know his own interests;
        \\and that if he were enlightened, if his eyes were opened to his real normal interests,
        \\man would at once cease to do nasty things, would at once become good and noble because,
        \\being enlightened and understanding his real advantage, he would see his own advantage in the
        \\good and nothing else, and we all know that not one man can, consciously, act against his own interests,
        \\consequently, so to say, through necessity, he would begin doing good? Oh, the babe! Oh, the pure,
        \\innocent child! Why, in the first place, when in all these thousands of years has there been a time
        \\when man has acted only from his own interest? What is to be done with the millions of facts that bear
        \\witness that men, consciously, that is fully understanding their real interests, have left them in the
        \\background and have rushed headlong on another path, to meet peril and danger,
        \\compelled to this course by nobody and by nothing, but, as it were, simply disliking the beaten track,
        \\and have obstinately, wilfully, struck out another difficult, absurd way, seeking it almost in the darkness.
        \\So, I suppose, this obstinacy and perversity were pleasanter to them than any advantage....
        \\Advantage! What is advantage? And will you take it upon yourself to define with perfect accuracy in what the
        \\advantage of man consists? And what if it so happens that a man's advantage, sometimes, not only may,
        \\but even must,  consist in his desiring in certain cases what is harmful to himself and not advantageous.
        \\And if so, if there can be such a case, the whole principle falls into dust. What do you think -
        \\are there such cases? You laugh; laugh away, gentlemen, but only answer me: have man's advantages been
        \\reckoned up with perfect certainty? Are there not some which not only have not been included but cannot
        \\possibly be included under any classification? You see, you gentlemen have, to the best of my knowledge,
        \\taken your whole register of human advantages from the averages of statistical figures and
        \\politico-economical formulas. Your advantages are prosperity, wealth, freedom, peace - and so on, and so on.
        \\So that the man who should, for instance, go openly and knowingly in opposition to all that list would to your thinking,
        \\and indeed mine, too, of course, be an obscurantist or an absolute madman: would not he? But, you know, this is
        \\what is surprising: why does it so happen that all these statisticians,  sages and lovers of humanity,
        \\when they reckon up human advantages invariably leave out one? They don't even take it into their reckoning
        \\in the form in which it should be taken, and the whole reckoning depends upon that. It would be no greater matter,
        \\they would simply have to take it, this advantage, and add it to the list. But the trouble is, that this strange
        \\advantage does not fall under any classification and is not in place in any list. I have a friend for instance ...
        \\Ech! gentlemen, but of course he is your friend, too; and indeed there is no one, no one to whom he is not a friend!
    ;
    const text_4 =
        \\Yes, but here I come to a stop! Gentlemen, you must excuse me for being over-philosophical;
        \\it's the result of forty years underground! Allow me to indulge my fancy. You see, gentlemen, reason is an excellent thing,
        \\there's no disputing that, but reason is nothing but reason and satisfies only the rational side of man's nature,
        \\while will is a manifestation of the whole life, that is, of the whole human life including reason and all the impulses.
        \\And although our life, in this manifestation of it, is often worthless, yet it is life and not simply extracting square roots.
        \\Here I, for instance, quite naturally want to live, in order to satisfy all my capacities for life, and not simply my capacity
        \\for reasoning, that is, not simply one twentieth of my capacity for life. What does reason know? Reason only knows what it has
        \\succeeded in learning (some things, perhaps, it will never learn; this is a poor comfort, but why not say so frankly?)
        \\and human nature acts as a whole, with everything that is in it, consciously or unconsciously, and, even it if goes wrong, it lives.
        \\I suspect, gentlemen, that you are looking at me with compassion; you tell me again that an enlightened and developed man,
        \\such, in short, as the future man will be, cannot consciously desire anything disadvantageous to himself, that that can be proved mathematically.
        \\I thoroughly agree, it can - by mathematics. But I repeat for the hundredth time, there is one case, one only, when man may consciously, purposely,
        \\desire what is injurious to himself, what is stupid, very stupid - simply in order to have the right to desire for himself even what is very stupid
        \\and not to be bound by an obligation to desire only what is sensible. Of course, this very stupid thing, this caprice of ours, may be in reality,
        \\gentlemen, more advantageous for us than anything else on earth, especially in certain cases. And in particular it may be more advantageous than
        \\any advantage even when it does us obvious harm, and contradicts the soundest conclusions of our reason concerning our advantage -
        \\for in any circumstances it preserves for us what is most precious and most important - that is, our personality, our individuality.
        \\Some, you see, maintain that this really is the most precious thing for mankind; choice can, of course, if it chooses, be in agreement
        \\with reason; and especially if this be not abused but kept within bounds. It is profitable and some- times even praiseworthy.
        \\But very often, and even most often, choice is utterly and stubbornly opposed to reason ... and ... and ... do you know that that,
        \\too, is profitable, sometimes even praiseworthy? Gentlemen, let us suppose that man is not stupid. (Indeed one cannot refuse to suppose that,
        \\if only from the one consideration, that, if man is stupid, then who is wise?) But if he is not stupid, he is monstrously ungrateful!
        \\Phenomenally ungrateful. In fact, I believe that the best definition of man is the ungrateful biped. But that is not all, that is not his worst defect;
        \\his worst defect is his perpetual moral obliquity, perpetual - from the days of the Flood to the Schleswig-Holstein period.
    ;
    const texts = [_][]const u8{ text_1, text_2, text_3, text_4 };
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 845;
    expected['b' - 'a'] = 155;
    expected['c' - 'a'] = 278;
    expected['d' - 'a'] = 359;
    expected['e' - 'a'] = 1_143;
    expected['f' - 'a'] = 222;
    expected['g' - 'a'] = 187;
    expected['h' - 'a'] = 507;
    expected['i' - 'a'] = 791;
    expected['j' - 'a'] = 12;
    expected['k' - 'a'] = 67;
    expected['l' - 'a'] = 423;
    expected['m' - 'a'] = 288;
    expected['n' - 'a'] = 833;
    expected['o' - 'a'] = 791;
    expected['p' - 'a'] = 197;
    expected['q' - 'a'] = 8;
    expected['r' - 'a'] = 432;
    expected['s' - 'a'] = 700;
    expected['t' - 'a'] = 1_043;
    expected['u' - 'a'] = 325;
    expected['v' - 'a'] = 111;
    expected['w' - 'a'] = 223;
    expected['x' - 'a'] = 7;
    expected['y' - 'a'] = 251;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "many small texts" {
    const texts = [_][]const u8{ "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc", "abbccc" };
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 50;
    expected['b' - 'a'] = 100;
    expected['c' - 'a'] = 150;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore the characters next to the letters in ASCII" {
    // Catches a range check such as 'A'...'z', or one that is off by one:
    // '@' and '[' surround the uppercase letters, '`' and '{' the lowercase ones.
    const texts = [_][]const u8{ "@[`{", "AZaz", "@A[Z`a{z" };
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 4;
    expected['z' - 'a'] = 4;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "ignore bytes outside ASCII" {
    // Catches a table of 128 counters indexed by the byte, and a narrowing cast of
    // the byte or of a decoded code point, which go out of bounds here.
    // No other test has a byte above 127.
    const texts = [_][]const u8{ "smørrebrød", "Ünïcödé", "日本語 text", "çà et là" };
    var expected: Frequencies = @splat(0);
    expected['b' - 'a'] = 1;
    expected['c' - 'a'] = 1;
    expected['d' - 'a'] = 2;
    expected['e' - 'a'] = 3;
    expected['l' - 'a'] = 1;
    expected['m' - 'a'] = 1;
    expected['n' - 'a'] = 1;
    expected['r' - 'a'] = 3;
    expected['s' - 'a'] = 1;
    expected['t' - 'a'] = 3;
    expected['x' - 'a'] = 1;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "a prime number of texts" {
    // Catches a fixed number of workers that share out texts.len / workers texts
    // each and forget the remainder, and a fixed-size array of tasks or results.
    const texts = @as([996][]const u8, @splat("z")) ++ [_][]const u8{"Az"};
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 1;
    expected['z' - 'a'] = 997;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "many large texts" {
    // Catches tasks that add to shared counters without synchronization, and so
    // lose counts. These texts are large enough for such tasks to interleave even
    // on a single CPU core, where they pass the smaller tests.
    const texts = @as([16][]const u8, @splat(repeat("The quick brown fox jumps over the lazy dog. ", 50_000)));
    var expected: Frequencies = @splat(0);
    expected['a' - 'a'] = 800_000;
    expected['b' - 'a'] = 800_000;
    expected['c' - 'a'] = 800_000;
    expected['d' - 'a'] = 800_000;
    expected['e' - 'a'] = 2_400_000;
    expected['f' - 'a'] = 800_000;
    expected['g' - 'a'] = 800_000;
    expected['h' - 'a'] = 1_600_000;
    expected['i' - 'a'] = 800_000;
    expected['j' - 'a'] = 800_000;
    expected['k' - 'a'] = 800_000;
    expected['l' - 'a'] = 800_000;
    expected['m' - 'a'] = 800_000;
    expected['n' - 'a'] = 800_000;
    expected['o' - 'a'] = 3_200_000;
    expected['p' - 'a'] = 800_000;
    expected['q' - 'a'] = 800_000;
    expected['r' - 'a'] = 1_600_000;
    expected['s' - 'a'] = 800_000;
    expected['t' - 'a'] = 1_600_000;
    expected['u' - 'a'] = 1_600_000;
    expected['v' - 'a'] = 800_000;
    expected['w' - 'a'] = 800_000;
    expected['x' - 'a'] = 800_000;
    expected['y' - 'a'] = 800_000;
    expected['z' - 'a'] = 800_000;
    const actual = try calculateFrequencies(testing.allocator, io, &texts);
    try testing.expectEqualSlices(u64, &expected, &actual);
}

test "free all memory when an allocation fails" {
    // Catches memory that is leaked when a later allocation fails, such as an
    // array of results without an errdefer.
    const texts = [_][]const u8{ "abc", "bcd", "cde", "def", "efg" };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        calculateFrequenciesTestFn,
        .{&texts},
    );
}
