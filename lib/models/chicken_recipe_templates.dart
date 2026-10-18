import 'nutrition.dart';

/// Receitas econômicas opcionais. As quantidades rendem uma refeição individual.
/// Frango e legumes são pesados crus; cortes com osso incluem o peso do osso.
/// Arroz, feijão, macarrão e mandioca são medidos depois do cozimento.
/// Sem macros fixos: óleo, pele, cortes e métodos de preparo variam.
const List<MealRecipe> chickenRecipeTemplates = [
  MealRecipe(
    id: 'frango-economico-desfiado-arroz-feijao',
    name: 'Frango desfiado com arroz e feijão',
    preparationMinutes: 35,
    instructions:
        'Cozinhe o filé com alho e cebola, desfie e misture com a cenoura. Sirva com arroz e feijão já cozidos. Ideal para marmitas.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 180,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Cenoura', quantity: 80, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 30, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-file-acebolado-batata',
    name: 'Filé de frango acebolado com batata',
    preparationMinutes: 30,
    instructions:
        'Doure o filé em frigideira com um pouco de água ou óleo medido. Junte cebola e alho, tampe até cozinhar por completo. Sirva com batata cozida.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 200,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Batata', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 50, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-file-abobora',
    name: 'Filé de frango grelhado com abóbora',
    preparationMinutes: 30,
    instructions:
        'Tempere o filé com alho, sal e limão. Grelhe até cozinhar por completo. Cozinhe a abóbora em cubos e sirva com o frango.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 200,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Abóbora', quantity: 180, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
      RecipeIngredient(name: 'Limão', quantity: 0.5, unit: 'un'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-macarrao-tomate',
    name: 'Macarrão com frango ao molho de tomate',
    preparationMinutes: 30,
    instructions:
        'Cozinhe o macarrão e pese depois de pronto. Refogue frango em cubos com cebola, acrescente molho de tomate e cozinhe bem antes de misturar.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 180,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Macarrão cozido', quantity: 160, unit: 'g'),
      RecipeIngredient(name: 'Molho de tomate', quantity: 80, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 30, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-cubos-legumes-arroz',
    name: 'Frango em cubos com legumes e arroz',
    preparationMinutes: 30,
    instructions:
        'Corte o frango em cubos, refogue com cebola e acrescente cenoura e abobrinha. Cozinhe tampado até o frango ficar pronto. Sirva com arroz.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 180,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Cenoura', quantity: 70, unit: 'g'),
      RecipeIngredient(name: 'Abobrinha', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 30, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-repolho-feijao',
    name: 'Frango com repolho e feijão',
    preparationMinutes: 25,
    instructions:
        'Grelhe o frango em tiras, refogue o repolho com cebola em outra panela e aqueça o feijão cozido. Monte o prato com os três.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 180,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Repolho', quantity: 140, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 120, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 30, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-arroz-de-panela',
    name: 'Arroz de panela com frango desfiado',
    preparationMinutes: 35,
    instructions:
        'Cozinhe e desfie o frango. Misture o arroz já cozido com frango, cenoura e molho de tomate; aqueça tudo até ficar uniforme.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 180,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 160, unit: 'g'),
      RecipeIngredient(name: 'Cenoura', quantity: 60, unit: 'g'),
      RecipeIngredient(name: 'Molho de tomate', quantity: 60, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 30, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-coxa-assada-mandioca',
    name: 'Coxa assada com mandioca',
    preparationMinutes: 55,
    instructions:
        'Tempere a coxa com alho, limão e sal. Asse até dourar e cozinhar totalmente junto ao osso. Cozinhe a mandioca separadamente. O peso da coxa inclui o osso.',
    ingredients: [
      RecipeIngredient(
        name: 'Coxa de frango crua com osso',
        quantity: 280,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Mandioca cozida', quantity: 160, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
      RecipeIngredient(name: 'Limão', quantity: 0.5, unit: 'un'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-coxa-ensopada-abobora',
    name: 'Coxa de frango ensopada com abóbora',
    preparationMinutes: 50,
    instructions:
        'Doure a coxa com cebola, junte água e cozinhe com tampa. Acrescente abóbora e cenoura até amaciarem. Confira o cozimento junto ao osso.',
    ingredients: [
      RecipeIngredient(
        name: 'Coxa de frango crua com osso',
        quantity: 280,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Abóbora', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Cenoura', quantity: 80, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 40, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-sobrecoxa-assada-batata',
    name: 'Sobrecoxa assada com batata',
    preparationMinutes: 55,
    instructions:
        'Tempere a sobrecoxa e asse com batata em pedaços. Vire no meio do preparo e confira que o frango cozinhou totalmente junto ao osso.',
    ingredients: [
      RecipeIngredient(
        name: 'Sobrecoxa de frango crua com osso',
        quantity: 280,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Batata', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 40, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-sobrecoxa-panela-arroz',
    name: 'Sobrecoxa de panela com arroz',
    preparationMinutes: 50,
    instructions:
        'Refogue a sobrecoxa com cebola, tomate e água. Cozinhe tampada até ficar macia e completamente cozida junto ao osso. Sirva com arroz.',
    ingredients: [
      RecipeIngredient(
        name: 'Sobrecoxa de frango crua com osso',
        quantity: 280,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Tomate', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 40, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-coxinha-asa-abobora',
    name: 'Coxinha da asa com abóbora assada',
    preparationMinutes: 50,
    instructions:
        'Tempere as coxinhas da asa e a abóbora com alho e sal. Asse em assadeira até o frango cozinhar completamente perto do osso. O peso inclui os ossos.',
    ingredients: [
      RecipeIngredient(
        name: 'Coxinha da asa de frango crua com osso',
        quantity: 300,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Abóbora', quantity: 200, unit: 'g'),
      RecipeIngredient(name: 'Alho', quantity: 5, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-coxinha-asa-arroz-feijao',
    name: 'Coxinha da asa com arroz e feijão',
    preparationMinutes: 50,
    instructions:
        'Asse ou cozinhe as coxinhas da asa já temperadas até ficarem totalmente prontas. Sirva com arroz e feijão cozidos e tomate fatiado.',
    ingredients: [
      RecipeIngredient(
        name: 'Coxinha da asa de frango crua com osso',
        quantity: 300,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Arroz cozido', quantity: 150, unit: 'g'),
      RecipeIngredient(name: 'Feijão cozido', quantity: 100, unit: 'g'),
      RecipeIngredient(name: 'Tomate', quantity: 80, unit: 'g'),
    ],
  ),
  MealRecipe(
    id: 'frango-economico-omelete-frango',
    name: 'Omelete de frango desfiado',
    preparationMinutes: 25,
    instructions:
        'Cozinhe e desfie o filé. Bata os ovos e misture frango, cebola e tomate. Tampe a frigideira e cozinhe até os ovos firmarem.',
    ingredients: [
      RecipeIngredient(
        name: 'Filé de peito de frango cru',
        quantity: 100,
        unit: 'g',
      ),
      RecipeIngredient(name: 'Ovos', quantity: 2, unit: 'un'),
      RecipeIngredient(name: 'Tomate', quantity: 80, unit: 'g'),
      RecipeIngredient(name: 'Cebola', quantity: 20, unit: 'g'),
    ],
  ),
];
