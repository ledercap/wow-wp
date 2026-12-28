local _, ns = ...

-- =====================================================================
-- Warpath :: Battleground notes by role
-- Data_BG.lua holds the maps, the routes, the general notes and the
-- flag-carrier (Protection warrior) sections. This file adds the other
-- roles: hunter (all three specs), and short melee / caster / healer
-- sections so every class sees something written for what it does.
--
-- Hunter notes are from Forever guides and Blizzard's hotfix notes
-- through Dec 22 2026; most per-map advice has a single source, and
-- lines marked (classic) are classic-era play that Forever has not been
-- seen to change.
-- =====================================================================

local D = ns.data

local HUNTER = { hunter = true }
local MELEE, CASTER, HEALER = { melee = true }, { caster = true }, { healer = true }

-- Role sections go in front of the general ones; general ones at the end.
local function add(key, sections)
    for _, bg in ipairs(D.bgs) do
        if bg.key == key then
            for i = #sections, 1, -1 do
                if sections[i].roles then table.insert(bg.notes, 1, sections[i]) end
            end
            for _, section in ipairs(sections) do
                if not section.roles then table.insert(bg.notes, section) end
            end
        end
    end
end

-- The same matchup lines apply in every battleground.
local function hunterMatchups()
    return { roles = HUNTER, title = "AGAINST EACH CLASS", blurb = "You have no interrupt and no stun of your own - only the pet's Intimidation. Distance is your defence.",
        { "Warrior", "Open at full range: Charge fails once they are in combat. Concussive Shot, pet on them, Freezing Trap at your own feet, Rapid Fire early." },
        { "Rogue", "Keep the pet beside you, Flare and Track Hidden, Hunter's Mark so they cannot restealth. Wing Clip after the opener and walk out of Evasion." },
        { "Mage", "Send the pet first. Arcane Shot and Serpent Sting go through Mana Shield; your Viper Sting cannot be dispelled by a mage." },
        { "Warlock", "Serpent Sting early, pet on the warlock not the demon, expect Fear and Death Coil. Lead the demon across a trap." },
        { "Druid", "Hunter's Mark beats Prowl. Scare Beast works on cat and bear form. Slow or trap right after a shapeshift." },
        { "Paladin and shaman", "A bubble blocks physical damage: keep Arcane Shot and Serpent Sting going. Kill Grounding and Earthbind totems (5 health) before a Viper Sting." },
        { "Priest", "Burst when the shield is down, Viper Sting first, stay outside Psychic Scream's 8 yards." },
        { "Another hunter", "Scare Beast their pet and fight the hunter. Closing into their dead zone still works." },
    }
end

-- ---------------------------------------------------------------------
-- Warsong Gulch
-- ---------------------------------------------------------------------
add("wsg", {
    { roles = HUNTER, title = "YOUR JOB - kill their flag carrier", blurb = "Guides rate Marksmanship and Beast Mastery top attackers here, and hunters poor carriers.",
        { "Mark, slow, then lock down", "Hunter's Mark the enemy carrier (it shows him through stealth), Concussive Shot, then the pet's Web or Intimidation. Call where he is going." },
        { "Trap the escort, not the carrier", "Freezing Trap in the path of the melee guarding him. Never Serpent Sting anything you want frozen." },
        { "Viper Sting their healer", "Priests and mages cannot remove poison; a paladin's Cleanse can. A Crocolisk's Dismember cuts healing on a healed carrier by a quarter." },
        { "Defending: trap the flag, flare the room", "Freezing Trap on the flag itself or the ramp, saved for the real push. Flare the flag stand when rogues are about and keep Track Humanoids on." },
        { "Watch from the roof and call it", "From our roof you see tunnel, ramp and graveyard. Type the exit - addon chat does not work in Forever battlegrounds. (classic)" },
        { "Kiting through midfield", "Scatter Shot a melee inside 8 yards, Concussive Shot, walk out. Aspect of the Cheetah dazes you for 4 seconds when hit - use Monkey in a fight." },
        { "If you must carry", "Feign Death and mounting DROP the flag. Monkey not Cheetah, Frost Trap behind you, keep the Insignia for a root, and hand off to a tank or healer as soon as one is near." },
    },
    hunterMatchups(),
    { roles = MELEE, title = "YOUR JOB - kill and escort", blurb = "Arms, Fury, rogue, enhancement, feral: you decide whether a flag moves.",
        { "Their carrier and their healers are the only targets", "Slow first (Hamstring, Crippling Poison, Frost Shock), then hit. A kill in midfield that touches neither is wasted." },
        { "Escort means peel", "Run beside our carrier and stop whoever reaches him. Do not run ahead." },
        { "Do not chase along the field", "If the target outruns you, go back to the flag that matters. A warrior needs a healer behind him to be worth anything." },
    },
    { roles = CASTER, title = "YOUR JOB - control the exits", blurb = "Mages, warlocks, shadow priests, elemental and balance.",
        { "Hold a choke, not the open field", "Their tunnel mouth and our ramp are where slows, roots, fears and Polymorph win flag runs. Frost mages and affliction warlocks are rated the best defenders here." },
        { "Peel for the carrier", "Polymorph or fear the melee on our carrier before you add damage to anyone." },
        { "Slow their carrier at range", "A slowed carrier is a dead carrier: you do not have to kill him yourself." },
    },
    { roles = HEALER, title = "YOUR JOB - the carrier lives or the game is lost", blurb = "Priest, shaman, druid, paladin.",
        { "Stay with the carrier", "Heal and dispel him from the grab to the capture; never let him cross midfield alone. Roots and snares come off before health goes up." },
        { "Paladins: bubbles drop the flag", "Divine Shield and Blessing of Protection on a carrier drop the flag. Blessing of Freedom is the one he wants." },
        { "Stand where he stands", "Both flags out: sit with the carrier on our roof, out of line of sight of their ranged." },
    },
    { title = "THE GAME", blurb = "Ten a side, first to three captures. No time limit reported.",
        { "You can only capture while our own flag is home", "So a team needs both jobs done: someone carrying, someone returning. If both flags are out, their carrier has to die before ours can score." },
        { "Fast captures beat kills", "A capture pays 180 honor (was 80) and 35 Warsong Outriders reputation. Midfield kills pay almost nothing by comparison." },
        { "Power-ups", "Speed boots are inside each tunnel. Each half of the field has a restoration hut (graveyard side) and a berserking hut (ramp side)." },
    },
})

-- ---------------------------------------------------------------------
-- Arathi Basin
-- ---------------------------------------------------------------------
add("ab", {
    { roles = HUNTER, title = "YOUR JOB - hold a node alone", blurb = "Marksmanship and Survival are rated strong defenders; Beast Mastery a strong roamer.",
        { "Any damage stops a banner click", "Multi-Shot, Arcane Shot, the pet, or an Explosive Trap on the flag all interrupt a capture. You can stop a cap from 35 yards." },
        { "Stand on the flag and do not chase", "Immolation or Explosive Trap where a capper has to stand, Frost Trap when the cooldown returns. Park the pet on the flag." },
        { "Track Humanoids, always", "You see riders coming before anyone. Hunter's Mark rogues and druids so they cannot restealth; Flare the flag when guarding alone. (classic)" },
        { "Call early, with a number", "Type '3 inc farm' the moment you see them. Addon chat does not work in Forever battlegrounds." },
        { "Gold Mine suits you", "Far from everything and lightly guarded: one guard who can beat a single attacker is all it needs." },
        { "Lumber Mill is your vantage", "From the cliff edge, Eagle Eye counts the enemy at Blacksmith and Farm. (classic)" },
        { "Roaming as Beast Mastery", "Travel on Aspect of the Cheetah and scout the next flag with Eyes of the Beast before you commit." },
        { "Two or three melee on your node", "Freezing Trap the first, Deterrence for the second, Counterattack off the parries. You only need to last until the graveyard sends help." },
    },
    hunterMatchups(),
    { roles = MELEE, title = "YOUR JOB - take nodes, hold nodes", blurb = "Kills only matter at a flag.",
        { "Fight on the flag", "Your damage interrupts captures. A fight ten yards off the flag lets one of them click it." },
        { "Rogues: the back-cap", "Subtlety is rated the best roamer: take the node they left empty, then leave before they return." },
        { "Never fight on the road", "If you are between nodes you are travelling. Get there." },
    },
    { roles = CASTER, title = "YOUR JOB - make the flag unclickable", blurb = "Area damage and dots on a flag stop every capture.",
        { "Stand at the node, cast at the flag", "Blizzard, Rain of Fire, dots and a wand all interrupt clicks. You defend a node better than anyone while you are alive." },
        { "Control the approach", "Slows and roots at the bridge or the road mouth buy the seconds reinforcements need." },
        { "Call incoming early", "You see them at range; say how many." },
    },
    { roles = HEALER, title = "YOUR JOB - keep the node standing", blurb = "Most healers belong with the main group at Blacksmith in the opening.",
        { "Heal the player on the flag", "The defender standing on the flag is the one who must not die." },
        { "Do not guard alone", "A lone healer loses a node slowly. Pair with a damage dealer or stay with the group." },
    },
})

-- ---------------------------------------------------------------------
-- Darkspear Islands
-- ---------------------------------------------------------------------
add("di", {
    { roles = HUNTER, title = "YOUR JOB - guard a base, shoot the carrier", blurb = "Bridges and open water make this a ranged map. Stay off the edges: the water kills.",
        { "Slow the flag carrier", "He already moves at 85% speed. Concussive Shot and a Frost Trap on his lane to the nearest base usually decide the delivery." },
        { "Marksmanship: punish anyone who stops", "Sniper Shot a carrier who stops at the middle flag; Hunter's Mark stealthers; burst the capper at your base." },
        { "Beast Mastery: roam the far bases", "While the crowd fights in the middle, go where the defenders are not - then chase the carrier." },
        { "Survival: trap the approach", "Trap the path to your flag and lay the second when the cooldown returns. A base flips in 60 seconds, so you only need to keep interrupting." },
        { "Frost Trap the bridge mouth", "The bridges are the only crossings. A slow there delays every reinforcement behind it. (classic)" },
        { "The Abandoned Tower favours you", "One guide says ranged on top can hit attackers who must drop down to reach the flag. If we hold it, that is your post." },
        { "If you carry the flag", "Run through your own team, Frost Trap behind, Monkey not Cheetah. Whether Feign Death drops this flag is not known - assume it does." },
    },
    hunterMatchups(),
    { roles = MELEE, title = "YOUR JOB - take the third base, kill the carrier", blurb = "Kills score nothing here; bases and flag deliveries do.",
        { "Hit their carrier at a bridge", "He is slowed to 85% and has nowhere to go but the water." },
        { "Push the Cove, not the Tower", "Melee cannot reach ranged on top of the Abandoned Tower. Shipwreck Cove over the west bridge is the takeable base." },
        { "Mind the edge", "A knockback into the water is a death. Fight on the inland side." },
    },
    { roles = CASTER, title = "YOUR JOB - hold the high ground and the bridges", blurb = "The map rewards range.",
        { "Slow and root at the bridge mouths", "Two crossings carry every reinforcement. Control there is worth more than damage in the middle." },
        { "Cast at the flag when defending", "Damage interrupts the assault click; a base takes 60 seconds to flip." },
        { "Knockbacks win fights at the coast", "Anyone you can put in the water is dead." },
    },
    { roles = HEALER, title = "YOUR JOB - the flag runner and the base guards", blurb = "Stay away from the coast.",
        { "Ride with the flag", "Every carrier is slowed to 85%, so a healed carrier is the difference between a delivery and a drop." },
        { "Otherwise sit on a base", "A healed defender on Camp or Ruins outlasts the 30-second respawn wave." },
    },
})

-- ---------------------------------------------------------------------
-- Alterac Valley
-- ---------------------------------------------------------------------
add("av", {
    { roles = HUNTER, title = "YOUR JOB - towers, chokes and healers", blurb = "Marksmanship and Survival are rated strong on both attack and defence here.",
        { "Assault: Volley the doorway", "Volley and Multi-Shot the defenders stacked behind bunker and tower doors. Volley stops if you move - stand still for the whole channel." },
        { "Defence: hold a choke", "Iceblood Tower or Tower Point: Explosive Trap on the push route, Frost Trap when the cooldown returns." },
        { "Kill the archers first", "Shoot tower archers from maximum range before the melee go in to cap. (classic)" },
        { "Let the pet tank", "Guards and lieutenants hit harder since Nov 25. Pet tanks, you Mend Pet. Feign Death sheds guards and captain adds." },
        { "Viper Sting healers in every push", "Then Arcane Shot and Summon Hawk on them. A drained healer loses the General fight." },
        { "Roam their graveyards", "Take an enemy-side graveyard when its defenders move up, and leave before they come back." },
        { "Lone Wolf: dismiss before the push", "Dismiss Pet is a 5-second cast. Call the pet back only to root a runner." },
    },
    hunterMatchups(),
    { roles = MELEE, title = "YOUR JOB - cap flags, kill captains", blurb = "Fury warriors are rated top attackers here.",
        { "Cap, then stand on it", "A tower flag has to stay ours until it burns. Kills beside it do nothing." },
        { "Follow the tank onto captains and Marshals", "They leash to their rooms now: fight inside." },
    },
    { roles = CASTER, title = "YOUR JOB - area damage on doors and flags", blurb = "Forty a side means every area spell hits something.",
        { "Burn the doorway", "Defenders stack behind tower and bunker doors. That is where your area damage belongs." },
        { "Defend a tower flag from inside", "Damage interrupts the recap click." },
    },
    { roles = HEALER, title = "YOUR JOB - the tank on every boss", blurb = "Captains, Marshals and Generals hit much harder since Nov 25.",
        { "Heal the tank through the pull", "Generals start with four buff stacks. If towers are still standing, expect the tank to need everything." },
        { "Stay alive for the General", "A push without healers at the end has wasted twenty minutes." },
    },
})
