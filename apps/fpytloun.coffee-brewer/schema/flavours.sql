-- Descriptive vocabulary grouped after the SCA / World Coffee Research wheel.
-- No wheel artwork or source descriptions are reproduced.
INSERT INTO flavour_notes (family, category, note)
SELECT family, category, unnest(string_split(terms, '|'))
FROM (VALUES
    ('${q:floral}', '${q:flowers}', '${q:notes_flowers}'),
    ('${q:floral}', '${q:tea}', '${q:notes_tea}'),
    ('${q:fruity}', '${q:berry}', '${q:notes_berry}'),
    ('${q:fruity}', '${q:dried_fruit}', '${q:notes_dried_fruit}'),
    ('${q:fruity}', '${q:citrus}', '${q:notes_citrus}'),
    ('${q:fruity}', '${q:orchard}', '${q:notes_orchard}'),
    ('${q:fruity}', '${q:tropical}', '${q:notes_tropical}'),
    ('${q:sour_fermented}', '${q:sour}', '${q:notes_sour}'),
    ('${q:sour_fermented}', '${q:alcohol}', '${q:notes_alcohol}'),
    ('${q:green_vegetal}', '${q:green}', '${q:notes_green}'),
    ('${q:green_vegetal}', '${q:vegetal}', '${q:notes_vegetal}'),
    ('${q:other}', '${q:papery}', '${q:notes_papery}'),
    ('${q:other}', '${q:chemical}', '${q:notes_chemical}'),
    ('${q:roasted}', '${q:cereal}', '${q:notes_cereal}'),
    ('${q:roasted}', '${q:smoke}', '${q:notes_smoke}'),
    ('${q:spices}', '${q:warm}', '${q:notes_warm}'),
    ('${q:nutty_cocoa}', '${q:nutty}', '${q:notes_nutty}'),
    ('${q:nutty_cocoa}', '${q:cocoa}', '${q:notes_cocoa}'),
    ('${q:sweet}', '${q:sugar}', '${q:notes_sugar}'),
    ('${q:sweet}', '${q:vanilla}', '${q:notes_vanilla}')
) AS wheel(family, category, terms);
