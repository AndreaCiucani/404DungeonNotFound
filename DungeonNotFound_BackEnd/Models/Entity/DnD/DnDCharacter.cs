using System.Text.Json.Serialization;

namespace _404DungeonNotFound.Models.Entity.DnD;

public sealed class DnDCharacter
{
    [JsonPropertyName("identity")]
    public Identity? Identity { get; set; }

    [JsonPropertyName("abilities")]
    public AbilityScores? Abilities { get; set; }

    [JsonPropertyName("abilityModifiers")]
    public AbilityScores? AbilityModifiers { get; set; }

    [JsonPropertyName("proficiencyBonus")]
    public string ProficiencyBonus { get; set; }

    [JsonPropertyName("inspiration")]
    public string Inspiration { get; set; }

    [JsonPropertyName("proficienciesAndLanguages")]
    public ProficienciesAndLanguages? ProficienciesAndLanguages { get; set; }

    [JsonPropertyName("savingThrows")]
    public SavingThrows? SavingThrows { get; set; }

    [JsonPropertyName("skills")]
    public Skills? Skills { get; set; }

    [JsonPropertyName("combat")]
    public Combat? Combat { get; set; }

    [JsonPropertyName("attacks")]
    public List<Attack> Attacks { get; set; } = new();

    [JsonPropertyName("equipment")]
    public Equipment? Equipment { get; set; }

    [JsonPropertyName("featuresAndTraits")]
    public List<FeatureTrait> FeaturesAndTraits { get; set; } = new();

    [JsonPropertyName("personality")]
    public Personality? Personality { get; set; }

    [JsonPropertyName("spellcasting")]
    public Spellcasting? Spellcasting { get; set; }
}

public sealed class Identity
{
    [JsonPropertyName("name")]
    public string? Name { get; set; }

    [JsonPropertyName("race")]
    public string? Race { get; set; }

    [JsonPropertyName("subrace")]
    public string? Subrace { get; set; }

    [JsonPropertyName("classes")]
    public List<CharacterClass> Classes { get; set; } = new();

    [JsonPropertyName("background")]
    public string? Background { get; set; }

    [JsonPropertyName("alignment")]
    public string? Alignment { get; set; }

    [JsonPropertyName("level")]
    public string Level { get; set; }

    [JsonPropertyName("experiencePostrings")]
    public string ExperiencePostrings { get; set; }
}

public sealed class CharacterClass
{
    [JsonPropertyName("name")]
    public string? Name { get; set; }

    [JsonPropertyName("subclass")]
    public string? Subclass { get; set; }

    [JsonPropertyName("level")]
    public string Level { get; set; }
}

public sealed class AbilityScores
{
    [JsonPropertyName("strength")]
    public string Strength { get; set; }

    [JsonPropertyName("dexterity")]
    public string Dexterity { get; set; }

    [JsonPropertyName("constitution")]
    public string Constitution { get; set; }

    [JsonPropertyName("stringelligence")]
    public string stringelligence { get; set; }

    [JsonPropertyName("wisdom")]
    public string Wisdom { get; set; }

    [JsonPropertyName("charisma")]
    public string Charisma { get; set; }
}

public sealed class ProficienciesAndLanguages
{
    [JsonPropertyName("armor")]
    public List<string> Armor { get; set; } = new();

    [JsonPropertyName("weapons")]
    public List<string> Weapons { get; set; } = new();

    [JsonPropertyName("tools")]
    public List<string> Tools { get; set; } = new();

    [JsonPropertyName("languages")]
    public List<string> Languages { get; set; } = new();
}

public sealed class SaveEntry
{
    [JsonPropertyName("proficient")]
    public bool Proficient { get; set; }

    [JsonPropertyName("bonus")]
    public string Bonus { get; set; }
}

public sealed class SavingThrows
{
    [JsonPropertyName("strength")]
    public SaveEntry? Strength { get; set; }

    [JsonPropertyName("dexterity")]
    public SaveEntry? Dexterity { get; set; }

    [JsonPropertyName("constitution")]
    public SaveEntry? Constitution { get; set; }

    [JsonPropertyName("stringelligence")]
    public SaveEntry? stringelligence { get; set; }

    [JsonPropertyName("wisdom")]
    public SaveEntry? Wisdom { get; set; }

    [JsonPropertyName("charisma")]
    public SaveEntry? Charisma { get; set; }
}

public sealed class SkillEntry
{
    [JsonPropertyName("ability")]
    public string? Ability { get; set; } // e.g., "dexterity"

    [JsonPropertyName("proficient")]
    public bool Proficient { get; set; }

    [JsonPropertyName("expertise")]
    public bool Expertise { get; set; }

    [JsonPropertyName("bonus")]
    public string Bonus { get; set; }
}

public sealed class Skills
{
    [JsonPropertyName("acrobatics")]
    public SkillEntry? Acrobatics { get; set; }

    [JsonPropertyName("animalHandling")]
    public SkillEntry? AnimalHandling { get; set; }

    [JsonPropertyName("arcana")]
    public SkillEntry? Arcana { get; set; }

    [JsonPropertyName("athletics")]
    public SkillEntry? Athletics { get; set; }

    [JsonPropertyName("deception")]
    public SkillEntry? Deception { get; set; }

    [JsonPropertyName("history")]
    public SkillEntry? History { get; set; }

    [JsonPropertyName("insight")]
    public SkillEntry? Insight { get; set; }

    [JsonPropertyName("stringimidation")]
    public SkillEntry? stringimidation { get; set; }

    [JsonPropertyName("investigation")]
    public SkillEntry? Investigation { get; set; }

    [JsonPropertyName("medicine")]
    public SkillEntry? Medicine { get; set; }

    [JsonPropertyName("nature")]
    public SkillEntry? Nature { get; set; }

    [JsonPropertyName("perception")]
    public SkillEntry? Perception { get; set; }

    [JsonPropertyName("performance")]
    public SkillEntry? Performance { get; set; }

    [JsonPropertyName("persuasion")]
    public SkillEntry? Persuasion { get; set; }

    [JsonPropertyName("religion")]
    public SkillEntry? Religion { get; set; }

    [JsonPropertyName("sleightOfHand")]
    public SkillEntry? SleightOfHand { get; set; }

    [JsonPropertyName("stealth")]
    public SkillEntry? Stealth { get; set; }

    [JsonPropertyName("survival")]
    public SkillEntry? Survival { get; set; }
}

public sealed class Combat
{
    [JsonPropertyName("armorClass")]
    public string ArmorClass { get; set; }

    [JsonPropertyName("initiative")]
    public string Initiative { get; set; }

    [JsonPropertyName("speedFeet")]
    public string SpeedFeet { get; set; }

    [JsonPropertyName("hitPostrings")]
    public HitPostrings? HitPostrings { get; set; }

    [JsonPropertyName("hitDice")]
    public HitDice? HitDice { get; set; }

    [JsonPropertyName("deathSaves")]
    public DeathSaves? DeathSaves { get; set; }
}

public sealed class HitPostrings
{
    [JsonPropertyName("current")]
    public string Current { get; set; }

    [JsonPropertyName("max")]
    public string Max { get; set; }

    [JsonPropertyName("temporary")]
    public string Temporary { get; set; }
}

public sealed class HitDice
{
    [JsonPropertyName("total")]
    public string? Total { get; set; }       // e.g., "3d6"

    [JsonPropertyName("remaining")]
    public string? Remaining { get; set; }   // e.g., "2d6"
}

public sealed class DeathSaves
{
    [JsonPropertyName("successes")]
    public string Successes { get; set; }

    [JsonPropertyName("failures")]
    public string Failures { get; set; }
}

public sealed class Attack
{
    [JsonPropertyName("name")]
    public string? Name { get; set; }

    [JsonPropertyName("attackBonus")]
    public string AttackBonus { get; set; }

    [JsonPropertyName("damage")]
    public string? Damage { get; set; }

    [JsonPropertyName("type")]
    public string? Type { get; set; }

    [JsonPropertyName("properties")]
    public List<string> Properties { get; set; } = new();
}

public sealed class Equipment
{
    [JsonPropertyName("currency")]
    public Currency? Currency { get; set; }

    [JsonPropertyName("items")]
    public List<Item> Items { get; set; } = new();
}

public sealed class Currency
{
    [JsonPropertyName("cp")]
    public string Cp { get; set; }

    [JsonPropertyName("sp")]
    public string Sp { get; set; }

    [JsonPropertyName("ep")]
    public string Ep { get; set; }

    [JsonPropertyName("gp")]
    public string Gp { get; set; }

    [JsonPropertyName("pp")]
    public string Pp { get; set; }
}

public sealed class Item
{
    [JsonPropertyName("name")]
    public string? Name { get; set; }

    [JsonPropertyName("quantity")]
    public string Quantity { get; set; }

    [JsonPropertyName("weightLb")]
    public double WeightLb { get; set; }

    [JsonPropertyName("notes")]
    public string? Notes { get; set; }
}

public sealed class FeatureTrait
{
    [JsonPropertyName("name")]
    public string? Name { get; set; }

    [JsonPropertyName("source")]
    public string? Source { get; set; }

    [JsonPropertyName("description")]
    public string? Description { get; set; }
}

public sealed class Personality
{
    [JsonPropertyName("traits")]
    public List<string> Traits { get; set; } = new();

    [JsonPropertyName("ideals")]
    public List<string> Ideals { get; set; } = new();

    [JsonPropertyName("bonds")]
    public List<string> Bonds { get; set; } = new();

    [JsonPropertyName("flaws")]
    public List<string> Flaws { get; set; } = new();
}

public sealed class Spellcasting
{
    [JsonPropertyName("spellcastingClass")]
    public string? SpellcastingClass { get; set; }

    [JsonPropertyName("spellcastingAbility")]
    public string? SpellcastingAbility { get; set; } // e.g., "stringelligence"

    [JsonPropertyName("spellSaveDC")]
    public string SpellSaveDC { get; set; }

    [JsonPropertyName("spellAttackBonus")]
    public string SpellAttackBonus { get; set; }

    [JsonPropertyName("spellSlots")]
    public SpellSlots? SpellSlots { get; set; }

    [JsonPropertyName("cantripsKnown")]
    public List<string> CantripsKnown { get; set; } = new();

    [JsonPropertyName("spellsPrepared")]
    public List<string> SpellsPrepared { get; set; } = new();
}

public sealed class SlotCount
{
    [JsonPropertyName("max")]
    public string Max { get; set; }

    [JsonPropertyName("used")]
    public string Used { get; set; }
}

public sealed class SpellSlots
{
    [JsonPropertyName("level1")]
    public SlotCount? Level1 { get; set; }

    [JsonPropertyName("level2")]
    public SlotCount? Level2 { get; set; }

    [JsonPropertyName("level3")]
    public SlotCount? Level3 { get; set; }

    [JsonPropertyName("level4")]
    public SlotCount? Level4 { get; set; }

    [JsonPropertyName("level5")]
    public SlotCount? Level5 { get; set; }

    [JsonPropertyName("level6")]
    public SlotCount? Level6 { get; set; }

    [JsonPropertyName("level7")]
    public SlotCount? Level7 { get; set; }

    [JsonPropertyName("level8")]
    public SlotCount? Level8 { get; set; }

    [JsonPropertyName("level9")]
    public SlotCount? Level9 { get; set; }
}
