import 'models.dart';

const seedRecipes = [
  Recipe(
    id: 'seed-rice',
    name: 'Pressure cooker rice',
    teluguName: 'అన్నం',
    category: 'Rice',
    tags: ['Everyday', 'Pressure cooker'],
    servings: 4,
    story: 'A pot of plain rice is where an everyday Telugu meal begins.',
    notes: 'Let the pressure release fully before opening the cooker.',
    ingredients: [
      Ingredient(name: 'Rice', teluguName: 'బియ్యం', amount: 1.5, unit: 'cup'),
      Ingredient(name: 'Water', teluguName: 'నీళ్లు', amount: 3, unit: 'cup'),
    ],
    steps: [
      RecipeStep(
        text: 'Rinse the rice until the water is nearly clear. Drain and add the measured water.',
        teluguText:
            'బియ్యాన్ని శుభ్రంగా కడిగి, నీరు వంపి, కొలిచిన నీళ్లు పోయండి.',
      ),
      RecipeStep(
        text: 'Cook on medium heat. Turn off the heat after the third whistle.',
        teluguText: 'మధ్య మంటపై మూడు విజిల్స్ వచ్చాక స్టవ్ ఆపండి.',
        vessel: 'Pressure cooker',
        whistles: 3,
      ),
      RecipeStep(
        text: 'Wait for the pressure to release naturally, then open and fluff the rice.',
        teluguText:
            'ఆవిరి పూర్తిగా తగ్గాక మూత తీసి అన్నాన్ని నెమ్మదిగా కలపండి.',
      ),
    ],
  ),
  Recipe(
    id: 'seed-tomato-rice',
    name: 'Tomato rice',
    teluguName: 'టమాటా అన్నం',
    category: 'Rice',
    tags: ['Lunch box', 'Weeknight'],
    servings: 4,
    story: 'A bright, tangy way to give cooked rice a second life.',
    ingredients: [
      Ingredient(
        name: 'Oil',
        teluguName: 'నూనె',
        amount: 2,
        unit: 'tbsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Mustard seeds',
        teluguName: 'ఆవాలు',
        amount: .5,
        unit: 'tsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Curry leaves',
        teluguName: 'కరివేపాకు',
        amount: 8,
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Onion',
        teluguName: 'ఉల్లిపాయ',
        amount: 1,
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Tomato',
        teluguName: 'టమాటా',
        amount: 3,
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Turmeric',
        teluguName: 'పసుపు',
        amount: .25,
        unit: 'tsp',
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Red chilli powder',
        teluguName: 'కారం',
        amount: .5,
        unit: 'tsp',
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Cooked rice',
        teluguName: 'అన్నం',
        amount: 3,
        unit: 'cup',
      ),
      Ingredient(
        name: 'Salt',
        teluguName: 'ఉప్పు',
        role: IngredientRole.finish,
      ),
      Ingredient(
        name: 'Coriander leaves',
        teluguName: 'కొత్తిమీర',
        amount: 2,
        unit: 'tbsp',
        role: IngredientRole.garnish,
      ),
    ],
    steps: [
      RecipeStep(
        text: 'Heat the oil. Let the mustard seeds pop, then add the curry leaves and chopped onion.',
        teluguText: 'నూనె వేడి చేసి ఆవాలు చిటపటలాడాక కరివేపాకు, తరిగిన ఉల్లిపాయ వేయండి.',
        vessel: 'Kadai',
      ),
      RecipeStep(
        text: 'Add chopped tomatoes, turmeric, chilli powder and salt. Cook until soft and jammy.',
        teluguText:
            'తరిగిన టమాటాలు, పసుపు, కారం, ఉప్పు వేసి మెత్తబడే వరకు ఉడికించండి.',
        vessel: 'Kadai',
        seconds: 360,
      ),
      RecipeStep(
        text: 'Fold in the cooked rice and finish with chopped coriander.',
        teluguText: 'అన్నం వేసి నెమ్మదిగా కలిపి కొత్తిమీర చల్లండి.',
      ),
    ],
  ),
  Recipe(
    id: 'seed-upma',
    name: 'Rava upma',
    teluguName: 'రవ్వ ఉప్మా',
    category: 'Breakfast',
    tags: ['Quick', 'Tiffin'],
    servings: 3,
    notes:
        'Pour the rava in a thin stream while stirring to keep the upma soft.',
    ingredients: [
      Ingredient(name: 'Rava', teluguName: 'రవ్వ', amount: 1, unit: 'cup'),
      Ingredient(name: 'Water', teluguName: 'నీళ్లు', amount: 2.5, unit: 'cup'),
      Ingredient(
        name: 'Oil',
        teluguName: 'నూనె',
        amount: 2,
        unit: 'tbsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Mustard seeds',
        teluguName: 'ఆవాలు',
        amount: .5,
        unit: 'tsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Urad dal',
        teluguName: 'మినప్పప్పు',
        amount: 1,
        unit: 'tsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Curry leaves',
        teluguName: 'కరివేపాకు',
        amount: 6,
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Onion',
        teluguName: 'ఉల్లిపాయ',
        amount: 1,
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Ginger',
        teluguName: 'అల్లం',
        amount: 1,
        unit: 'tsp',
        role: IngredientRole.masalaBase,
      ),
      Ingredient(
        name: 'Salt',
        teluguName: 'ఉప్పు',
        role: IngredientRole.finish,
      ),
      Ingredient(
        name: 'Lemon juice',
        teluguName: 'నిమ్మరసం',
        amount: 1,
        unit: 'tbsp',
        role: IngredientRole.garnish,
      ),
    ],
    steps: [
      RecipeStep(
        text: 'Dry-roast the rava on low heat until fragrant. Set it aside.',
        teluguText:
            'రవ్వను చిన్న మంటపై వాసన వచ్చే వరకు వేయించి పక్కన పెట్టండి.',
        vessel: 'Kadai',
        seconds: 180,
      ),
      RecipeStep(
        text: 'Warm the oil. Add mustard, urad dal and curry leaves. Stir in chopped onion and ginger until soft.',
        teluguText: 'నూనెలో ఆవాలు, మినప్పప్పు, కరివేపాకు వేసి, ఉల్లిపాయ అల్లం మెత్తబడే వరకు వేయించండి.',
        vessel: 'Kadai',
      ),
      RecipeStep(
        text: 'Bring the salted water to a boil. Slowly rain in the rava, stirring continuously. Cover and cook on low.',
        teluguText: 'ఉప్పు వేసిన నీళ్లు మరిగాక కలుపుతూ రవ్వను నెమ్మదిగా పోయండి. మూత పెట్టి చిన్న మంటపై ఉడికించండి.',
        vessel: 'Kadai',
        seconds: 240,
      ),
      RecipeStep(
        text:
            'Turn off the heat. Fluff with a fork and finish with lemon juice.',
        teluguText: 'స్టవ్ ఆపి ఉప్మాను నెమ్మదిగా కలిపి నిమ్మరసం వేయండి.',
      ),
    ],
  ),
  Recipe(
    id: 'seed-perugannam',
    name: 'Perugannam',
    teluguName: 'పెరుగన్నం',
    category: 'Rice',
    tags: ['Curd rice', 'Comfort food'],
    servings: 4,
    story: 'Cool, soft curd rice makes a gentle finish to a hot meal.',
    notes: 'Let the rice cool before adding the curd.',
    ingredients: [
      Ingredient(
        name: 'Cooked rice',
        teluguName: 'అన్నం',
        amount: 2,
        unit: 'cup',
      ),
      Ingredient(
        name: 'Plain yogurt',
        teluguName: 'పెరుగు',
        amount: 1.5,
        unit: 'cup',
      ),
      Ingredient(name: 'Milk', teluguName: 'పాలు', amount: .25, unit: 'cup'),
      Ingredient(
        name: 'Oil',
        teluguName: 'నూనె',
        amount: 1,
        unit: 'tbsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Mustard seeds',
        teluguName: 'ఆవాలు',
        amount: .5,
        unit: 'tsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Curry leaves',
        teluguName: 'కరివేపాకు',
        amount: 6,
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Ginger',
        teluguName: 'అల్లం',
        amount: 1,
        unit: 'tsp',
        role: IngredientRole.tempering,
      ),
      Ingredient(
        name: 'Salt',
        teluguName: 'ఉప్పు',
        role: IngredientRole.finish,
      ),
    ],
    steps: [
      RecipeStep(
        text: 'Mash the cooled cooked rice gently, then stir in the yogurt, milk and salt.',
        teluguText:
            'చల్లారిన అన్నాన్ని కొద్దిగా మెదిపి పెరుగు, పాలు, ఉప్పు కలపండి.',
      ),
      RecipeStep(
        text: 'Heat oil and let the mustard seeds pop. Add curry leaves and chopped ginger, and turn off the heat.',
        teluguText: 'నూనె వేడి చేసి ఆవాలు చిటపటలాడాక కరివేపాకు, అల్లం వేసి స్టవ్ ఆపండి.',
        vessel: 'Tadka pan',
      ),
      RecipeStep(
        text: 'Fold the tempering into the rice and serve cool.',
        teluguText: 'తాలింపును పెరుగన్నంలో కలిపి చల్లగా వడ్డించండి.',
      ),
    ],
  ),
];
