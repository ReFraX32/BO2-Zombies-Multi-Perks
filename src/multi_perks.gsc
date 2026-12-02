#include maps\mp\_utility;
#include common_scripts\utility;
#include maps\mp\gametypes_zm\_hud_util;
#include maps\mp\zombies\_zm_weapons;
#include maps\mp\zombies\_zm_stats;
#include maps\mp\zombies\_zm_perks;
#include maps\mp\zombies\_zm_utility;
#include maps\mp\zombies\_zm_score;
#include maps\mp\zombies\_zm_laststand;
#include maps\mp\zombies\_zm_spawner;

main()
{
    level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
}

init()
{
    level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
    level thread preload_poltergeist_fx_watcher();

    // Winter's Wail: white mist cloud + blue glow, both ship with every map
    level._effect["winters_wail"] = loadfx( "weapon/thunder_gun/fx_thundergun_smoke_cloud" );
    level._effect["winters_wail_eyes"] = loadfx( "maps/zombie/fx_zombie_eye_returned_blue" );
    level._effect["vigor_rush_impact"] = loadfx("impacts/fx_large_woodhit");
    
    level.multi_mule_kick_machine = getEnt("vending_additionalprimaryweapon", "targetname");
    level.multi_juggernog_machine = getEnt("vending_jugg", "targetname");
    level.multi_staminup_machine = getEnt("vending_marathon", "targetname");
    level.multi_speedcola_machine = getEnt("vending_sleight", "targetname");
    level.multi_quickrevive_machine = getEnt("vending_revive", "targetname");
    level.multi_doubletap_machine = getEnt("vending_doubletap", "targetname");
    
    if(isDefined(level.multi_mule_kick_machine))
        level.multi_mule_kick_origin = level.multi_mule_kick_machine.origin;
    if(isDefined(level.multi_juggernog_machine))
        level.multi_juggernog_origin = level.multi_juggernog_machine.origin;
    if(isDefined(level.multi_staminup_machine))
        level.multi_staminup_origin = level.multi_staminup_machine.origin;
    if(isDefined(level.multi_speedcola_machine))
        level.multi_speedcola_origin = level.multi_speedcola_machine.origin;
    if(isDefined(level.multi_quickrevive_machine))
        level.multi_quickrevive_origin = level.multi_quickrevive_machine.origin;
    if(isDefined(level.multi_doubletap_machine))
        level.multi_doubletap_origin = level.multi_doubletap_machine.origin;
    
    dvar_val = getDvarFloat("perk_weapRateMultiplier");
    if(dvar_val <= 0.0)
        level.default_weap_rate_mult = 1.0;
    else
        level.default_weap_rate_mult = dvar_val;

    dvar_reload = getDvarFloat("perk_weapReloadMultiplier");
    if(dvar_reload <= 0.0)
        level.default_weap_reload_mult = 0.5;
    else
        level.default_weap_reload_mult = dvar_reload;
    
    level.get_player_weapon_limit = ::custom_get_player_weapon_limit;
    level._game_module_point_adjustment = ::point_crusher_multiplier;
    level.original_game_module_game_end_check = level._game_module_game_end_check;
    level._game_module_game_end_check = ::fighters_fizz_game_end_check;
    level.upside_down_perk_machines = [];
    level.upside_down_perk_types = [];
    level thread register_zombie_damage_callback( ::custom_zombie_damage_multiplier );
    level thread register_zombie_death_event_callback( ::vulture_zombie_death );
    level thread register_zombie_death_event_callback( ::fighters_fizz_zombie_death );
    level thread register_zombie_death_event_callback( ::crusaders_zombie_death );
    if(!isDefined(level.player_damage_callbacks))
        level.player_damage_callbacks = [];
    if(level.player_damage_callbacks.size == 0)
        level.player_damage_callbacks[0] = ::multi_perks_player_damage_wrapper;
    level thread enforce_mod_compatibility();

    level.vulture_stink_clouds = [];

    level.perk_purchase_limit = 99;

    // Who's Who: the chugabud code ships in every map's fastfile (included by _zm_perks)
    // but _zm_perks only enables it when the map sets zombiemode_using_chugabud_perk
    // (Die Rise only). Calling init() ourselves defines level.chugabud_laststand_func,
    // which is the hook _zm.gsc uses to run the clone last-stand on every map.
    maps\mp\zombies\_zm_chugabud::init();
    // custom last stand: keeps perks, weapons and mod upgrades in shadow mode
    // (the stock one strips everything via the "fake_death" notify, see perk_think)
    level.chugabud_laststand_func = ::whos_who_laststand;

    if (getdvar("mapname") == "zm_tomb")
    {
        level.tomb_doubletap_origin = (-580, 3620, -295);
        level thread spawn_custom_doubletap_machine();
        level thread init_custom_wunderfizz();
    }

    if (getdvar("mapname") == "zm_prison")
    {
        level.prison_staminup_origin = (197, 8462, 779);
        level thread spawn_custom_staminup_machine();
        level.staminup_bottle = "zombie_perk_bottle_doubletap";

        level.prison_quickrevive_origin = (1948, 10319, 1336);
        level thread spawn_custom_quickrevive_machine();
        level.quickrevive_bottle = "zombie_perk_bottle_sleight";
    }
    else
    {
        level.staminup_bottle = "zombie_perk_bottle_marathon";
        level.quickrevive_bottle = "zombie_perk_bottle_revive";
    }

    if ( getdvar("mapname") == "zm_buried" || getdvar("mapname") == "zm_tomb" )
    {
        level._effect["exo_slam_explosion"] = level._effect["divetonuke_groundhit"];
    }
    else
    {
        level._effect["exo_slam_explosion"] = loadfx("explosions/fx_default_explosion");
    }

    level thread monitor_spent_points();
    level._zm_blocker_trigger_think_return_override = ::repairman_barrier_override;
    level.original_zbarrier_tear_override = level.zbarrier_zombie_tear_notetrack_override;
    level.zbarrier_zombie_tear_notetrack_override = ::repairman_tear_chunk_callback;
    level thread init_multi_perks_magicbox();

    level thread onPlayerConnect();
}

is_tomb_generator_2_powered()
{
    if(getdvar("mapname") != "zm_tomb")
        return true;

    if(!isDefined(level.zone_capture) || !isDefined(level.zone_capture.zones))
        return false;

    foreach(zone in level.zone_capture.zones)
    {
        if(isDefined(zone.script_int) && zone.script_int == 2)
        {
            return zone maps\mp\zombies\_zm_utility::ent_flag("player_controlled");
        }
    }
    return false;
}

monitor_tomb_doubletap_power(machine)
{
    level endon("game_ended");
    machine.is_powered = undefined;
    while(true)
    {
        powered = is_tomb_generator_2_powered();
        if(!isDefined(machine.is_powered) || machine.is_powered != powered)
        {
            machine.is_powered = powered;
            if(powered)
                machine setmodel("zombie_vending_marathon_on");
            else
                machine setmodel("zombie_vending_marathon");
        }
        wait 1.0;
    }
}

spawn_custom_doubletap_machine()  
{  
    if(!isDefined(level.tomb_doubletap_origin)) return;
    
    position = level.tomb_doubletap_origin;
    angles = (0, 90, 0);
      
    machine = spawn("script_model", position);
    machine setmodel("zombie_vending_marathon");
    machine.angles = angles;
    level.tomb_doubletap_machine = machine;
    
    collision = spawn("script_model", position, 1);
    collision.angles = angles;
    collision setmodel("zm_collision_perks1");
    collision.script_noteworthy = "clip";
    collision disconnectpaths();

    level thread monitor_tomb_doubletap_power(machine);
}

spawn_custom_staminup_machine()
{  
    if(!isDefined(level.prison_staminup_origin)) return;
    
    position = level.prison_staminup_origin;
    angles = (0, 180, 0);
      
    machine = spawn("script_model", position);
    machine setmodel("p6_zm_al_vending_doubletap2_on");
    machine.angles = angles;
    
    collision = spawn("script_model", position, 1);
    collision.angles = angles;
    collision setmodel("zm_collision_perks1");
    collision.script_noteworthy = "clip";
    collision disconnectpaths();
}

spawn_custom_quickrevive_machine()
{  
    if(!isDefined(level.prison_quickrevive_origin)) return;
    
    position = level.prison_quickrevive_origin;
    angles = (0, 180, 0);
      
    machine = spawn("script_model", position);
    machine setmodel("p6_zm_al_vending_sleight_on");
    machine.angles = angles;
    level.prison_quickrevive_machine = machine;
    
    collision = spawn("script_model", position, 1);
    collision.angles = angles;
    collision setmodel("zm_collision_perks1");
    collision.script_noteworthy = "clip";
    collision disconnectpaths();
}

motd_afterlife_perk_preservation_watcher()
{
    self endon("disconnect");
    self endon("death");

    if(getdvar("mapname") != "zm_prison")
        return;

    while(true)
    {
        while(!is_true(self.keep_perks) && !is_true(self.afterlife))
            wait 0.1;

        if(is_true(self.keep_perks))
        {
            saved_muscle_milk = is_true(self.has_muscle_milk);
            saved_whos_who = is_true(self.has_whos_who);
            saved_fighters_fizz = is_true(self.has_fighters_fizz);
            saved_no_bear = is_true(self.has_no_bear_brew);
            saved_no_bear_upg = is_true(self.has_no_bear_brew_upgrade);
            saved_pack_a_box = isDefined(self.pack_a_box_level) ? self.pack_a_box_level : 0;
            saved_repairman_lvl = isDefined(self.repairman_level) ? self.repairman_level : 0;
            saved_qr = is_true(self.had_quickrevive) || self hasPerk("specialty_quickrevive") || saved_muscle_milk || saved_whos_who || saved_fighters_fizz;

            saved_timeslip = isDefined(self.timeslip_level) ? self.timeslip_level : 0;
            saved_guardian_lvl = isDefined(self.guardian_angel_level) ? self.guardian_angel_level : 0;
            saved_vulture_lvl = isDefined(self.vulture_level) ? self.vulture_level : (is_true(self.has_vulture) ? 1 : 0);
            saved_jugger = is_true(self.had_juggernog) || self hasPerk("specialty_armorvest") || (saved_timeslip > 0) || (saved_guardian_lvl > 0) || (saved_vulture_lvl > 0);

            saved_multi_staminup = isDefined(self.multi_staminup_counter) ? self.multi_staminup_counter : 0;
            saved_exo = is_true(self.has_jetpack);
            saved_bandolier_lvl = isDefined(self.bandolier_bandit_level) ? self.bandolier_bandit_level : 0;
            saved_bandolier_stash = isDefined(self.bandolier_stash) ? self.bandolier_stash : [];
            saved_blood = is_true(self.has_blood_bullets);
            saved_nitrogen = is_true(self.has_nitrogen_cooled);
            saved_cashback_lvl = isDefined(self.cashback_level) ? self.cashback_level : 0;
            saved_tactiquilla_lvl = isDefined(self.tactiquilla_level) ? self.tactiquilla_level : 0;
            saved_tombstone = is_true(self.has_tombstone);
            saved_ext_custom = self capture_external_custom_perks();
            saved_custom_zm = self append_custom_zm_perks([]);
            saved_speedcola = is_true(self.had_speedcola) || self hasPerk("specialty_fastreload") || (saved_cashback_lvl > 0) || (saved_tactiquilla_lvl > 0) || saved_tombstone;
            saved_vigor_lvl = isDefined(self.vigor_rush_level) ? self.vigor_rush_level : (is_true(self.has_vigor_rush) ? 1 : 0);
            saved_crusaders_lvl = isDefined(self.crusaders_level) ? self.crusaders_level : (is_true(self.has_crusaders_ale) ? 1 : 0);
            saved_doubletap = is_true(self.had_doubletap) || self hasPerk("specialty_rof") || (saved_vigor_lvl > 0) || (saved_crusaders_lvl > 0);

            while(is_true(self.afterlife) || isDefined(self.e_afterlife_corpse) || is_true(self.keep_perks))
                wait 0.1;

            wait 0.3;

            foreach(czp in saved_custom_zm)
            {
                if(!self hasPerk(czp))
                    self maps\mp\zombies\_zm_perks::give_perk(czp);
            }
            if(saved_ext_custom.size > 0)
                self thread restore_external_custom_perks(saved_ext_custom);

            if(saved_qr)
            {
                if(!self hasPerk("specialty_quickrevive"))
                {
                    level.solo_game_free_player_quickrevive = 1;
                    self maps\mp\zombies\_zm_perks::give_perk("specialty_quickrevive");
                }
                if(saved_muscle_milk)
                {
                    level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
                    self.has_muscle_milk = true;
                    self.muscle_milk_cooldown = false;
                    self notify("muscle_milk_restart");
                    self thread monitor_muscle_milk();
                }
                if(saved_whos_who)
                {
                    self.has_whos_who = true;
                    self maps\mp\zombies\_zm_perks::give_perk("specialty_finalstand");
                }
                if(saved_fighters_fizz)
                {
                    self.has_fighters_fizz = true;
                }
                if(saved_no_bear)
                {
                    self.has_no_bear_brew = true;
                }
                if(saved_no_bear_upg)
                {
                    self.has_no_bear_brew_upgrade = true;
                    self.can_move_box_this_round = true;
                }
                if(saved_pack_a_box > 0)
                {
                    self.has_pack_a_box = true;
                    self.pack_a_box_level = saved_pack_a_box;
                }
                if(saved_repairman_lvl > 0)
                {
                    self.has_repairman = true;
                    self.repairman_level = saved_repairman_lvl;
                    self.repairman_price = 2000 * (self.repairman_level + 1);
                }
                self.had_quickrevive = true;
            }

            if(saved_jugger && self hasPerk("specialty_armorvest"))
            {
                if(saved_vulture_lvl > 0)
                {
                    self.has_vulture = true;
                    self.vulture_level = saved_vulture_lvl;
                    self.vulture_price = 3000 * self.vulture_level;
                    self.can_buy_vulture = true;
                }
                if(saved_timeslip > 0)
                {
                    self.has_timeslip = true;
                    self.timeslip_level = saved_timeslip;
                }
                if(saved_guardian_lvl > 0)
                {
                    self.has_guardian_angel = true;
                    self.guardian_angel_level = saved_guardian_lvl;
                }
                self.had_juggernog = true;
            }

            if(self hasPerk("specialty_longersprint"))
            {
                if(saved_multi_staminup > 0)
                    self.multi_staminup_counter = saved_multi_staminup;
                if(saved_exo)
                    self.has_jetpack = true;
                if(saved_bandolier_lvl > 0)
                {
                    self.has_bandolier_bandit = true;
                    self.bandolier_bandit_level = saved_bandolier_lvl;
                    self.bandolier_stash = saved_bandolier_stash;
                }
                if(saved_blood)
                {
                    self.has_blood_bullets = true;
                    self thread blood_bullets_think();
                }
                if(saved_nitrogen)
                {
                    self.has_nitrogen_cooled = true;
                    self thread nitrogen_cooled_think();
                }
                self.had_staminup = true;
            }

            if(saved_speedcola && self hasPerk("specialty_fastreload"))
            {
                if(saved_cashback_lvl > 0)
                {
                    self.has_cashback = true;
                    self.cashback_level = saved_cashback_lvl;
                    self.cashback_price = 2000;
                    self.can_buy_cashback = (saved_cashback_lvl < 4);
                }
                if(saved_tactiquilla_lvl > 0)
                {
                    self.has_tactiquilla = true;
                    self.tactiquilla_level = saved_tactiquilla_lvl;
                    self thread tactiquilla_sprint_fire_think();
                    self thread tactiquilla_ammo_refund_think();
                }
                if(saved_tombstone)
                {
                    self.has_tombstone = true;
                    self.can_buy_tombstone = false;
                }
                self.had_speedcola = true;
            }

            if(saved_doubletap && self hasPerk("specialty_rof"))
            {
                if(saved_vigor_lvl > 0)
                {
                    self.has_vigor_rush = true;
                    self.vigor_rush_level = saved_vigor_lvl;
                    self.vigor_rush_price = 3000 * (self.vigor_rush_level + 1);
                    self.can_buy_vigor_rush = true;
                }
                if(saved_crusaders_lvl > 0)
                {
                    self.has_crusaders_ale = true;
                    self.crusaders_level = saved_crusaders_lvl;
                    self.crusaders_price = 2000 * (self.crusaders_level + 1);
                    self.can_buy_crusaders_ale = true;
                }
                self.had_doubletap = true;
            }
        }
        else
        {
            self.has_muscle_milk = false;
            self.had_quickrevive = false;
            self.has_whos_who = false;
            self.has_fighters_fizz = false;
            self.fighters_fizz_price = 3500;
            self.can_buy_muscle_milk = false;
            self.can_buy_whos_who = false;
            self.can_buy_fighters_fizz = false;
            self.has_no_bear_brew = false;
            self.no_bear_brew_price = 2000;
            self.can_buy_no_bear_brew = false;
            self.has_no_bear_brew_upgrade = false;
            self.no_bear_brew_upgrade_price = 2000;
            self.can_buy_no_bear_brew_upgrade = false;
            self.can_move_box_this_round = false;
            self.has_pack_a_box = false;
            self.pack_a_box_level = 0;
            self.can_buy_pack_a_box = false;
            self.has_repairman = false;
            self.repairman_level = 0;
            self.repairman_price = 2000;
            self.can_buy_repairman = false;
            self.muscle_milk_cooldown = false;
            self notify("muscle_milk_restart");

            self.multi_staminup_counter = 0;
            self.had_staminup = false;
            self.has_jetpack = false;
            self.can_buy_jetpack = false;
            self.can_buy_staminup = false;
            self.has_bandolier_bandit = false;
            self.bandolier_bandit_level = 0;
            self.bandolier_bandit_price = 3000;
            self.can_buy_bandolier_bandit = false;
            self.bandolier_stash = [];
            if(isDefined(self.bandolier_hud))
            {
                self.bandolier_hud destroy();
                self.bandolier_hud = undefined;
            }
            self.has_blood_bullets = false;
            self.can_buy_blood_bullets = false;
            self.has_nitrogen_cooled = false;
            self.can_buy_nitrogen_cooled = false;
            self notify("stop_blood_bullets");
            self notify("stop_nitrogen_cooled");
            self setmovespeedscale(1.0);
            self unsetperk("specialty_unlimitedsprint");
            self setclientdvar("player_sprintTime", "4.0");
            self setclientdvar("player_sprintUnlimited", "0");

            self.had_mule_kick = false;
            self.multi_mule_kick_counter = 1;
            self.mule_kick_price = self.starting_mule_kick_price;
            self.weapon_limit_counter = 3;
            self.can_buy_multi_mule = false;
            self.has_ethereal_razor = false;
            self.ethereal_razor_level = 0;
            self.ethereal_razor_price = 3000;
            self.can_buy_ethereal_razor = false;

            self.had_juggernog = false;
            self.multi_juggernog_counter = 1;
            self.jugger_price = self.starting_jugger_price;
            self.has_vulture = false;
            self.vulture_level = 0;
            self.vulture_price = 3000;
            self.can_buy_vulture = false;
            self.can_buy_multi_jugger = false;
            self.has_dam_a_nade = false;
            self.dam_a_nade_level = 0;
            self.dam_a_nade_price = 2500;
            self.can_buy_dam_a_nade = false;
            self.has_winters_wail = false;
            self.winters_wail_charges = 0;
            self.has_vigor_rush = false;
            self.vigor_rush_level = 0;
            self.vigor_rush_price = 3000;
            self.can_buy_vigor_rush = false;
            self notify("stop_vigor_rush");
            self.has_crusaders_ale = false;
            self.crusaders_level = 0;
            self.crusaders_price = 2000;
            self.can_buy_crusaders_ale = false;
            self.has_timeslip = false;
            self.timeslip_level = 0;
            self.timeslip_price = 2500;
            self.timeslip_upgrade_price = 2500;
            self.can_buy_timeslip = false;
            self.has_guardian_angel = false;
            self.guardian_angel_level = 0;
            self.guardian_angel_price = 4000;
            self.guardian_angel_upgrade_price = 2000;
            self.can_buy_guardian_angel = false;
            self.guardian_angel_active = false;
            self.guardian_angel_charging = false;
            self.guardian_angel_kills = 0;
            self.guardian_angel_buffer_active = false;

            self.had_speedcola = false;
            self.multi_speedcola_counter = 0;
            self.can_buy_speedcola = false;
            self.has_pointcrusher = false;
            self.can_buy_pointcrusher = false;
            self.has_tombstone = false;
            self.tombstone_price = 2000;
            self.can_buy_tombstone = false;
            self.has_cashback = false;
            self.cashback_level = 0;
            self.cashback_price = 3000;
            self.can_buy_cashback = false;
            self.has_tactiquilla = false;
            self.tactiquilla_level = 0;
            self.tactiquilla_price = 2000;
            self.tactiquilla_upgrade_price = 1500;
            self.can_buy_tactiquilla = false;
            self.tactiquilla_active_speed_scale = undefined;
            self tactiquilla_restore_reload_sprint();
            self unsetperk("specialty_sprintrecovery");
            self setclientdvar("perk_weapReloadMultiplier", "" + level.default_weap_reload_mult);

            self.had_doubletap = false;
            self.multi_doubletap_counter = 0;
            self.can_buy_doubletap = false;
            self.has_punch_a_cola = false;
            self.can_buy_punch_a_cola = false;
            self setclientdvar("perk_weapRateMultiplier", "" + level.default_weap_rate_mult);

            while(is_true(self.afterlife) || isDefined(self.e_afterlife_corpse))
                wait 0.1;
        }

        wait 0.2;
    }
}

create_trigger_radius(hint_text, origin)
{
    trigger = spawn("trigger_radius", origin, 1, 70, 70);
    trigger setcursorhint("HINT_NOICON");
    trigger sethintstring(hint_text);
    trigger setinvisibletoall();
    if(isPlayer(self))
    {
        trigger setvisibletoplayer(self);
        trigger thread trigger_auto_cleanup(self);
    }
    return trigger;
}

trigger_auto_cleanup(player)
{
    self endon("death");
    player waittill_any("death", "disconnect", "perk_acquired");
    if(isDefined(self))
        self delete();
}

onPlayerConnect()
{
    for(;;)
    {
        level waittill("connected", player);
        level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
        player thread onPlayerSpawned();
    }
}

onPlayerSpawned()
{
    self endon("disconnect");
    level endon("game_ended");
    for(;;)
    {
        self waittill("spawned_player");
        level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
        if(getdvar("mapname") == "zm_prison")
        {
            self.waiting_to_revive = 1;
        }
        self reset_perk_values();
        self notify("tombstone_player_respawned");
        self thread monitor_last_safe_position();
        self thread monitor_vulture_stink_shared();
        self thread check_proximity_to_machines();
        self thread perk_bought_check();
        self thread monitor_staminup_speed();
        self thread monitor_juggernog_health();
        self thread dam_a_nade_round_watcher();
        self thread fighters_fizz_watcher();
        self thread tombstone_coop_watcher();
        self thread monitor_crusaders_round_repair();
        self thread monitor_multi_pap_machine();
        self thread monitor_player_weapons();
        self thread multi_perks_inactive_box_watcher();
        self thread motd_afterlife_perk_preservation_watcher();
    }
}

reset_perk_values()
{
    self.hasMuleKickOnce = false;
    self.multi_mule_kick_counter = 1;
    self.starting_mule_kick_price = 4000;
    self.mule_kick_price = self.starting_mule_kick_price;
    self.weapon_limit_counter = 3;
    self.original_mule_kick_machine_location = undefined;
    self.current_mule_kick_trigger = undefined;
    self.last_mule_kick_purchase_time = 0;
    self.can_buy_multi_mule = false;

    self.hasJuggernogOnce = false;
    self.multi_juggernog_counter = 1;
    self.starting_jugger_price = 5000;
    self.jugger_price = self.starting_jugger_price;
    self.original_jugger_machine_location = undefined;
    self.current_jugger_trigger = undefined;
    self.last_jugger_purchase_time = 0;
    self.can_buy_multi_jugger = false;

    self.has_vulture = false;
    self.vulture_level = 0;
    self.vulture_price = 3000;
    self.can_buy_vulture = false;
    self.vulture_stink_active = false;

    self.has_ethereal_razor = false;
    self.ethereal_razor_level = 0;
    self.ethereal_razor_price = 3000;
    self.can_buy_ethereal_razor = false;

    self.has_dam_a_nade = false;
    self.dam_a_nade_level = 0;
    self.dam_a_nade_price = 2500;
    self.can_buy_dam_a_nade = false;

    self.hasJetpackOnce = false;
    self.jetpack_price = 4000;
    self.has_jetpack = false;
    self.original_staminup_machine_location = undefined;
    self.current_staminup_trigger = undefined;
    self.last_staminup_purchase_time = 0;
    self.can_buy_jetpack = false;

    self.multi_staminup_counter = 0;
    self.starting_staminup_price = 2000;
    self.staminup_price = self.starting_staminup_price;
    self.can_buy_staminup = false;
    self setmovespeedscale(1.0);

    self.has_bandolier_bandit = false;
    self.bandolier_bandit_level = 0;
    self.bandolier_bandit_price = 3000;
    self.can_buy_bandolier_bandit = false;
    self.bandolier_stash = [];
    self.bandolier_prev_stock = [];
    self.bandolier_hud = undefined;

    self.has_blood_bullets = false;
    self.blood_bullets_price = 3000;
    self.can_buy_blood_bullets = false;

    self.has_nitrogen_cooled = false;
    self.nitrogen_cooled_price = 2000;
    self.can_buy_nitrogen_cooled = false;

    self.hasPointCrusherOnce = false;
    self.multi_pointcrusher_counter = 0;
    self.starting_pointcrusher_price = 4000;
    self.pointcrusher_price = self.starting_pointcrusher_price;
    self.point_multiplier = 1;
    self.original_speedcola_machine_location = undefined;
    self.current_speedcola_trigger = undefined;
    self.last_speedcola_purchase_time = 0;
    self.can_buy_pointcrusher = false;

    self.multi_speedcola_counter = 0;
    self.starting_speedcola_price = 3000;
    self.speedcola_price = self.starting_speedcola_price;
    self.can_buy_speedcola = false;
    if(isDefined(level.default_weap_reload_mult))
    {
        self setclientdvar("perk_weapReloadMultiplier", "" + level.default_weap_reload_mult);
        setdvar("perk_weapReloadMultiplier", level.default_weap_reload_mult);
    }

    self.has_tombstone = false;
    self.tombstone_price = 2000;
    self.can_buy_tombstone = false;
    self.tombstone_solo_active = false;
    self.tombstone_saved_lives = undefined;

    self.has_cashback = false;
    self.cashback_level = 0;
    self.cashback_price = 3000;
    self.can_buy_cashback = false;

    self.has_tactiquilla = false;
    self.tactiquilla_level = 0;
    self.tactiquilla_price = 2000;
    self.tactiquilla_upgrade_price = 1500;
    self.can_buy_tactiquilla = true;
    self.tactiquilla_multikill_count = 0;
    self.tactiquilla_is_reloading = false;
    self.tactiquilla_sprint_blocked_for_reload = false;

    self.has_repairman = false;
    self.repairman_level = 0;
    self.repairman_price = 2000;
    self.can_buy_repairman = true;

    self.has_muscle_milk = false;
    self.muscle_milk_price = 3000;
    self.muscle_milk_cooldown = false;
    self.original_quickrevive_machine_location = undefined;
    self.current_quickrevive_trigger = undefined;
    self.last_quickrevive_purchase_time = 0;
    self.can_buy_muscle_milk = true;

    self.has_whos_who = false;
    self.whos_who_price = 2000;
    self.can_buy_whos_who = true;
    self.whos_who_active = false;

    self.has_fighters_fizz = false;
    self.fighters_fizz_price = 3500;
    self.can_buy_fighters_fizz = true;

    self.has_no_bear_brew = false;
    self.no_bear_brew_price = 2000;
    self.can_buy_no_bear_brew = true;
    self.has_no_bear_brew_upgrade = false;
    self.no_bear_brew_upgrade_price = 2000;
    self.can_buy_no_bear_brew_upgrade = false;
    self.can_move_box_this_round = false;

    self.has_pack_a_box = false;
    self.pack_a_box_level = 0;
    self.pack_a_box_price = 2500;
    self.can_buy_pack_a_box = true;

    self.has_timeslip = false;
    self.timeslip_level = 0;
    self.timeslip_price = 2500;
    self.timeslip_upgrade_price = 2500;
    self.can_buy_timeslip = false;

    self.has_guardian_angel = false;
    self.guardian_angel_level = 0;
    self.guardian_angel_price = 4000;
    self.guardian_angel_upgrade_price = 2000;
    self.can_buy_guardian_angel = false;
    self.guardian_angel_active = false;
    self.guardian_angel_charging = false;
    self.guardian_angel_kills = 25;
    self.guardian_angel_kills_needed = 25;
    self.guardian_angel_buffer_active = false;
    self.last_guardian_buffer_time = 0;

    self.hasPunchColaOnce = false;
    self.multi_punchcola_counter = 1;
    self.starting_punchcola_price = 5000;
    self.punchcola_price = self.starting_punchcola_price;
    self.punchcola_damage_level = 1;
    self.original_doubletap_machine_location = undefined;
    self.current_doubletap_trigger = undefined;
    self.last_doubletap_purchase_time = 0;
    self.can_buy_punchcola = false;

    self.has_winters_wail = false;
    self.winters_wail_price = 4000;
    self.winters_wail_charges = 0;
    self.winters_wail_lock = false;
    self.winters_wail_invulnerable = false;
    self.can_buy_winters_wail = false;

    self.has_doubletap_1 = false;
    self.doubletap_1_counter = 1;
    self.starting_doubletap_1_price = 2000;
    self.doubletap_1_price = self.starting_doubletap_1_price;
    self.doubletap_1_level = 0;
    self.can_buy_doubletap_1 = false;

    self.has_vigor_rush = false;
    self.vigor_rush_level = 0;
    self.vigor_rush_price = 3000;
    self.can_buy_vigor_rush = false;

    self.has_crusaders_ale = false;
    self.crusaders_level = 0;
    self.crusaders_price = 2000;
    self.can_buy_crusaders_ale = false;

    self.multi_pap_levels = [];
    if(isDefined(self.multi_pap_prompt_hud))
    {
        self.multi_pap_prompt_hud destroy();
        self.multi_pap_prompt_hud = undefined;
    }
    if(isDefined(self.multi_pap_lvl_hud))
    {
        self.multi_pap_lvl_hud destroy();
        self.multi_pap_lvl_hud = undefined;
    }
    if(isDefined(level.default_weap_rate_mult))
    {
        self setclientdvar("perk_weapRateMultiplier", "" + level.default_weap_rate_mult);
        setdvar("perk_weapRateMultiplier", level.default_weap_rate_mult);
    }

    self.had_mule_kick = false;
    self.had_juggernog = false;
    self.had_staminup = false;
    self.had_speedcola = false;
    self.had_quickrevive = false;
    self.had_doubletap = false;
    self.buy_quickrevive_trigger = undefined;

    self.machine_is_in_use = false;
    self.is_purchasing = false;
    self.num_perks = 0;
    self.perk_reminder = 0;
    self.perk_count = 0;
    self.perks_given = 0;
}

is_perk_paused(perk)
{
    if(isDefined(self.disabled_perks) && isDefined(self.disabled_perks[perk]) && self.disabled_perks[perk])
        return true;
    return false;
}

is_perk_machine_powered(perk_name)
{
    if(getdvar("mapname") == "zm_tomb" && perk_name == "specialty_rof")
        return is_tomb_generator_2_powered();

    vending_triggers = getentarray("zombie_vending", "targetname");
    for(i = 0; i < vending_triggers.size; i++)
    {
        trig = vending_triggers[i];
        if(isDefined(trig.script_noteworthy) && trig.script_noteworthy == perk_name)
        {
            if(isDefined(trig.power_on))
                return (trig.power_on == 1);
        }
    }
    return true;
}

get_perk_name_for_type(perk_type)
{
    switch(perk_type)
    {
        case "mule_kick":
            return "specialty_additionalprimaryweapon";
        case "jugger":
            return "specialty_armorvest";
        case "staminup":
        case "staminup_buy":
            return "specialty_longersprint";
        case "speedcola":
            return "specialty_fastreload";
        case "quickrevive":
        case "quickrevive_buy":
            return "specialty_quickrevive";
        case "doubletap":
        case "doubletap_buy":
            return "specialty_rof";
    }
    return undefined;
}

cleanup_perk_trigger(perk_type)
{
    if(perk_type == "mule_kick" && isDefined(self.current_mule_kick_trigger))
    {
        self.current_mule_kick_trigger delete();
        self.current_mule_kick_trigger = undefined;
    }
    else if(perk_type == "jugger" && isDefined(self.current_jugger_trigger))
    {
        self.current_jugger_trigger delete();
        self.current_jugger_trigger = undefined;
    }
    else if(perk_type == "staminup" && isDefined(self.current_staminup_trigger))
    {
        self.current_staminup_trigger delete();
        self.current_staminup_trigger = undefined;
    }
    else if(perk_type == "staminup_buy" && isDefined(self.buy_staminup_trigger))
    {
        self.buy_staminup_trigger delete();
        self.buy_staminup_trigger = undefined;
    }
    else if(perk_type == "speedcola" && isDefined(self.current_speedcola_trigger))
    {
        self.current_speedcola_trigger delete();
        self.current_speedcola_trigger = undefined;
    }
    else if(perk_type == "quickrevive" && isDefined(self.current_quickrevive_trigger))
    {
        self.current_quickrevive_trigger delete();
        self.current_quickrevive_trigger = undefined;
    }
    else if(perk_type == "quickrevive_buy" && isDefined(self.buy_quickrevive_trigger))
    {
        self.buy_quickrevive_trigger delete();
        self.buy_quickrevive_trigger = undefined;
    }
    else if(perk_type == "doubletap" && isDefined(self.current_doubletap_trigger))
    {
        self.current_doubletap_trigger delete();
        self.current_doubletap_trigger = undefined;
    }
    else if(perk_type == "doubletap_buy" && isDefined(self.buy_doubletap_trigger))
    {
        self.buy_doubletap_trigger delete();
        self.buy_doubletap_trigger = undefined;
    }
}

is_machine_inverted(ent)
{
    if(!isDefined(ent) || !isDefined(ent.angles))
        return false;

    pitch = angleClamp180(ent.angles[0]);
    roll = angleClamp180(ent.angles[2]);
    return (abs(pitch) > 90 || abs(roll) > 90);
}

find_vending_trigger_for_noteworthy(script_noteworthy)
{
    if(!isDefined(script_noteworthy))
        return undefined;

    vending_triggers = getentarray("zombie_vending", "targetname");
    if(!isDefined(vending_triggers))
        return undefined;

    for(i = 0; i < vending_triggers.size; i++)
    {
        if(isDefined(vending_triggers[i].script_noteworthy) && vending_triggers[i].script_noteworthy == script_noteworthy)
            return vending_triggers[i];
    }
    return undefined;
}

resolve_machine_origin(ent, script_noteworthy, perk_type)
{
    if(!is_machine_inverted(ent))
        return ent.origin;

    if(!isDefined(level.upside_down_perk_types))
        level.upside_down_perk_types = [];
    if(isDefined(perk_type))
        level.upside_down_perk_types[perk_type] = true;
    if(isDefined(script_noteworthy))
        level.upside_down_perk_types[script_noteworthy] = true;

    trig = find_vending_trigger_for_noteworthy(script_noteworthy);
    start_pos = ent.origin - (0, 0, 5);
    end_pos = ent.origin - (0, 0, 260);
    trace = bullettrace(start_pos, end_pos, 0, ent);

    if(isDefined(trig) && isDefined(trig.clip) && isDefined(trace["entity"]) && trace["entity"] == trig.clip)
    {
        trace = bullettrace(trace["position"] - (0, 0, 5), end_pos, 0, trig.clip);
    }

    if(trace["fraction"] < 1.0 && trace["position"][2] < ent.origin[2] - 20)
        return trace["position"];

    if(isDefined(trig) && trig.origin[2] < ent.origin[2] - 10)
        return trig.origin;

    return ent.origin;
}

is_near_perk_machine(machine_location, perk_ref)
{
    if(!isDefined(machine_location))
        return false;

    if(isDefined(perk_ref) && isDefined(level.upside_down_perk_types) && is_true(level.upside_down_perk_types[perk_ref]))
    {
        return (distance2d(self.origin, machine_location) <= 75 && self.origin[2] >= machine_location[2] - 165 && self.origin[2] <= machine_location[2] + 85);
    }

    return (distance(self.origin, machine_location) <= 70);
}

get_perk_machine_location(perk_type)
{
    targetname = undefined;
    script_noteworthy = undefined;
    
    switch(perk_type)
    {
        case "mule_kick":
            targetname = "vending_additionalprimaryweapon";
            script_noteworthy = "specialty_additionalprimaryweapon";
            break;
        case "jugger":
            targetname = "vending_jugg";
            script_noteworthy = "specialty_armorvest";
            break;
        case "staminup":
        case "staminup_buy":
            if(getDvar("mapname") == "zm_prison" && isDefined(level.prison_staminup_origin))
                return level.prison_staminup_origin;
            targetname = "vending_marathon";
            script_noteworthy = "specialty_longersprint";
            break;
        case "speedcola":
            targetname = "vending_sleight";
            script_noteworthy = "specialty_fastreload";
            break;
        case "quickrevive":
        case "quickrevive_buy":
            if(getDvar("mapname") == "zm_tomb")
                return (2355.26, 5033.44, -303.875);
            if(getDvar("mapname") == "zm_prison" && isDefined(level.prison_quickrevive_origin))
                return level.prison_quickrevive_origin;
            targetname = "vending_revive";
            script_noteworthy = "specialty_quickrevive";
            break;
        case "doubletap":
        case "doubletap_buy":
            if(getDvar("mapname") == "zm_tomb" && isDefined(level.tomb_doubletap_origin))
                return level.tomb_doubletap_origin;
            targetname = "vending_doubletap";
            script_noteworthy = "specialty_rof";
            break;
    }
    
    if(isDefined(targetname))
    {
        ent = getEnt(targetname, "targetname");
        if(isDefined(ent))
            return resolve_machine_origin(ent, script_noteworthy, perk_type);
    }
    
    if(isDefined(script_noteworthy))
    {
        vending_triggers = getentarray("zombie_vending", "targetname");
        for(i = 0; i < vending_triggers.size; i++)
        {
            if(isDefined(vending_triggers[i].script_noteworthy) && vending_triggers[i].script_noteworthy == script_noteworthy)
                return vending_triggers[i].origin;
        }
    }
    
    switch(perk_type)
    {
        case "mule_kick":
            if(isDefined(level.multi_mule_kick_origin)) return level.multi_mule_kick_origin;
            break;
        case "jugger":
            if(isDefined(level.multi_juggernog_origin)) return level.multi_juggernog_origin;
            break;
        case "staminup":
        case "staminup_buy":
            if(isDefined(level.multi_staminup_origin)) return level.multi_staminup_origin;
            break;
        case "speedcola":
            if(isDefined(level.multi_speedcola_origin)) return level.multi_speedcola_origin;
            break;
        case "quickrevive":
            if(isDefined(level.multi_quickrevive_origin)) return level.multi_quickrevive_origin;
            break;
        case "doubletap":
        case "doubletap_buy":
            if(isDefined(level.multi_doubletap_origin)) return level.multi_doubletap_origin;
            break;
    }
    
    return undefined;
}

get_player_perk_machine_location(perk_type)
{
    loc = undefined;
    switch(perk_type)
    {
        case "mule_kick":
            loc = self.original_mule_kick_machine_location;
            break;
        case "jugger":
            loc = self.original_jugger_machine_location;
            break;
        case "staminup":
            loc = self.original_staminup_machine_location;
            break;
        case "speedcola":
            loc = self.original_speedcola_machine_location;
            break;
        case "quickrevive":
            loc = self.original_quickrevive_machine_location;
            break;
        case "doubletap":
            loc = self.original_doubletap_machine_location;
            break;
    }
    
    if(!isDefined(loc))
    {
        loc = get_perk_machine_location(perk_type);
        if(isDefined(loc))
        {
            switch(perk_type)
            {
                case "mule_kick": self.original_mule_kick_machine_location = loc; break;
                case "jugger": self.original_jugger_machine_location = loc; break;
                case "staminup": self.original_staminup_machine_location = loc; break;
                case "speedcola": self.original_speedcola_machine_location = loc; break;
                case "quickrevive": self.original_quickrevive_machine_location = loc; break;
                case "doubletap": self.original_doubletap_machine_location = loc; break;
            }
        }
    }
    else if(getDvar("mapname") == "zm_highrise")
    {
        fresh_loc = get_perk_machine_location(perk_type);
        if(isDefined(fresh_loc))
        {
            loc = fresh_loc;
            switch(perk_type)
            {
                case "mule_kick": self.original_mule_kick_machine_location = loc; break;
                case "jugger": self.original_jugger_machine_location = loc; break;
                case "staminup": self.original_staminup_machine_location = loc; break;
                case "speedcola": self.original_speedcola_machine_location = loc; break;
                case "quickrevive": self.original_quickrevive_machine_location = loc; break;
                case "doubletap": self.original_doubletap_machine_location = loc; break;
            }
        }
    }
    return loc;
}

check_proximity_to_machines()
{
    self endon("disconnect");
    self endon("death");
    
    while(true)
    {
        if(is_true(self.afterlife))
        {
            self cleanup_perk_trigger("mule_kick");
            self cleanup_perk_trigger("jugger");
            self cleanup_perk_trigger("staminup");
            self cleanup_perk_trigger("staminup_buy");
            self cleanup_perk_trigger("speedcola");
            self cleanup_perk_trigger("quickrevive");
            self cleanup_perk_trigger("quickrevive_buy");
            self cleanup_perk_trigger("doubletap");
            self cleanup_perk_trigger("doubletap_buy");
            wait 0.2;
            continue;
        }

        if(self hasPerk("specialty_additionalprimaryweapon") && !self.is_purchasing)
            self check_perk_proximity("mule_kick", self get_player_perk_machine_location("mule_kick"), self.last_mule_kick_purchase_time);
        
        if(self hasPerk("specialty_armorvest") && !self.is_purchasing)
            self check_perk_proximity("jugger", self get_player_perk_machine_location("jugger"), self.last_jugger_purchase_time);
        
        if(self hasPerk("specialty_longersprint") && !self.is_purchasing)
            self check_perk_proximity("staminup", self get_player_perk_machine_location("staminup"), self.last_staminup_purchase_time);
        else if(getdvar("mapname") == "zm_prison" && !self hasPerk("specialty_longersprint") && !self.is_purchasing)
            self check_perk_proximity("staminup_buy", level.prison_staminup_origin, 0);
        
        if(self hasPerk("specialty_fastreload") && !self.is_purchasing)
            self check_perk_proximity("speedcola", self get_player_perk_machine_location("speedcola"), self.last_speedcola_purchase_time);
        
        if(self hasPerk("specialty_quickrevive") && !self.is_purchasing)
        {
            all_qr_bought = self.has_muscle_milk && self.has_whos_who && self.has_fighters_fizz && (self.has_no_bear_brew && self.has_no_bear_brew_upgrade) && (self.pack_a_box_level >= 5) && !self.can_buy_repairman;
            self check_perk_proximity("quickrevive", self get_player_perk_machine_location("quickrevive"), self.last_quickrevive_purchase_time, all_qr_bought);
        }
        else if(getdvar("mapname") == "zm_prison" && !self hasPerk("specialty_quickrevive") && !self.is_purchasing)
            self check_perk_proximity("quickrevive_buy", level.prison_quickrevive_origin, 0);

        if(self hasPerk("specialty_rof") && !self.is_purchasing)
            self check_perk_proximity("doubletap", self get_player_perk_machine_location("doubletap"), self.last_doubletap_purchase_time);
        else if(getdvar("mapname") == "zm_tomb" && !self hasPerk("specialty_rof") && !self.is_purchasing)
            self check_perk_proximity("doubletap_buy", level.tomb_doubletap_origin, 0);
        else if(!self hasPerk("specialty_rof") && !self.is_purchasing)
        {
            dt_loc = self get_player_perk_machine_location("doubletap");
            if(isDefined(dt_loc) && distance(self.origin, dt_loc) <= 70)
            {
                if(self adsButtonPressed())
                {
                    held = true;
                    for(i = 0; i < 12; i++)
                    {
                        wait 0.05;
                        if(!self adsButtonPressed() || distance(self.origin, dt_loc) > 70)
                        {
                            held = false;
                            break;
                        }
                    }
                    if(held)
                    {
                        self playsound("evt_perk_deny");
                        self iprintln("^1Requires Double Tap Root Beer first!");
                        while(self adsButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        
        wait 0.2;
    }
}

check_perk_proximity(perk_type, machine_location, last_purchase_time, additional_condition)
{
    if(!isDefined(machine_location))
        return;

    if(getdvar("mapname") == "zm_tomb" && (perk_type == "doubletap" || perk_type == "doubletap_buy"))
    {
        if(!is_tomb_generator_2_powered())
        {
            if(distance(self.origin, machine_location) <= 70 && !self.machine_is_in_use)
            {
                if(!isDefined(self.current_doubletap_trigger) && !isDefined(self.buy_doubletap_trigger))
                {
                    self.buy_doubletap_trigger = spawn("trigger_radius", machine_location, 1, 100, 128);
                    self.buy_doubletap_trigger setcursorhint("HINT_NOICON");
                    self.buy_doubletap_trigger sethintstring("Power must be turned on");
                    self.buy_doubletap_trigger setinvisibletoall();
                    self.buy_doubletap_trigger setvisibletoplayer(self);
                    self.buy_doubletap_trigger.is_power_off_prompt = true;
                }
            }
            else
            {
                cleanup_perk_trigger(perk_type);
            }
            return;
        }
        else
        {
            if(isDefined(self.buy_doubletap_trigger) && is_true(self.buy_doubletap_trigger.is_power_off_prompt))
            {
                self.buy_doubletap_trigger delete();
                self.buy_doubletap_trigger = undefined;
            }
            if(isDefined(self.current_doubletap_trigger) && is_true(self.current_doubletap_trigger.is_power_off_prompt))
            {
                self.current_doubletap_trigger delete();
                self.current_doubletap_trigger = undefined;
            }
        }
    }

    perk_name = get_perk_name_for_type(perk_type);
    if(isDefined(perk_name) && !is_perk_machine_powered(perk_name))
    {
        cleanup_perk_trigger(perk_type);
        return;
    }
        
    if(self is_near_perk_machine(machine_location, perk_type) && !self.machine_is_in_use && (!isDefined(additional_condition) || !additional_condition))
    {
        if(GetTime() - last_purchase_time >= 200)
        {
            if(perk_type == "mule_kick")
                self thread show_multi_mule_kick_prompt();
            else if(perk_type == "jugger")
                self thread show_multi_juggernog_prompt();
            else if(perk_type == "staminup")
                self thread show_staminup_prompt();
            else if(perk_type == "staminup_buy")
                self thread show_staminup_buy_prompt();
            else if(perk_type == "speedcola")
                self thread show_speedcola_pointcrusher_prompt();
            else if(perk_type == "quickrevive")
                self thread show_muscle_milk_prompt();
            else if(perk_type == "quickrevive_buy")
                self thread show_quickrevive_buy_prompt();
            else if(perk_type == "doubletap")
                self thread show_punchcola_prompt();
            else if(perk_type == "doubletap_buy")
                self thread show_doubletap_buy_prompt();
        }
    }
    else
    {
        cleanup_perk_trigger(perk_type);
    }
}

show_perk_prompt_core(trigger_var, perk_name, price, machine_location, purchase_func, extra_condition)
{
    while(self isTouching(trigger_var) && self hasPerk(perk_name) && !self.machine_is_in_use && !self.is_purchasing && !extra_condition)
    {
        if(self useButtonPressed() && self.score >= price && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            if(isDefined(trigger_var))
            {
                trigger_var delete();
                trigger_var = undefined;
            }
            if(distance(self.origin, machine_location) <= 70)
                self thread [[purchase_func]]();
            break;
        }
        else if(self useButtonPressed() && self.score < price)
        {
            if(distance(self.origin, machine_location) <= 70)
            {
                self playsound("evt_perk_deny");
                self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                while(self useButtonPressed())
                    wait 0.05;
            }
        }
        wait 0.1;
    }
}

show_buy_prompt_core(trigger_var, perk_name, price, machine_location, purchase_func)
{
    while(self isTouching(trigger_var) && !self hasPerk(perk_name) && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(self useButtonPressed() && self.score >= price && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            if(isDefined(trigger_var))
            {
                trigger_var delete();
                trigger_var = undefined;
            }
            if(distance(self.origin, machine_location) <= 70)
                self thread [[purchase_func]]();
            break;
        }
        else if(self useButtonPressed() && self.score < price)
        {
            if(distance(self.origin, machine_location) <= 70)
            {
                self playsound("evt_perk_deny");
                self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                while(self useButtonPressed())
                    wait 0.05;
            }
        }
        wait 0.1;
    }
}

show_multi_mule_kick_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_additionalprimaryweapon") || self.is_purchasing || !self.can_buy_multi_mule)
        return;
    if(isDefined(self.current_mule_kick_trigger))
        return;
    self.current_mule_kick_trigger = self create_trigger_radius("Hold ^3[{+activate}]^7 for Multi-Mule Kick [Cost: " + self.mule_kick_price + "]", self.original_mule_kick_machine_location + (0, 0, 30));
    self show_perk_prompt_core(self.current_mule_kick_trigger, "specialty_additionalprimaryweapon", self.mule_kick_price, self.original_mule_kick_machine_location, ::process_multi_mule_kick_purchase, false);
    if(isDefined(self.current_mule_kick_trigger))
    {
        self.current_mule_kick_trigger delete();
        self.current_mule_kick_trigger = undefined;
    }
}

get_jugg_hint_string(is_aiming)
{
    hint = "";
    if(is_aiming)
    {
        if(self.can_buy_ethereal_razor)
            hint = "Hold ^3[{+activate}]^7 for Ethereal Razor [Cost: " + self.ethereal_razor_price + "]";
        if(self.can_buy_dam_a_nade)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Dam-A-Nade [Cost: " + self.dam_a_nade_price + "]";
        }
        if(self.can_buy_guardian_angel && (!self.has_guardian_angel || self.guardian_angel_level == 1))
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(!self.has_guardian_angel)
                hint += "Press ^3[{+breath_sprint}]^7 for Guardian Angel Ale [Cost: " + self.guardian_angel_price + "]";
            else
                hint += "Press ^3[{+breath_sprint}]^7 for Upgrade Guardian Angel Ale [Cost: " + self.guardian_angel_upgrade_price + "]";
        }
    }
    else
    {
        if(self.can_buy_multi_jugger)
            hint = "Hold ^3[{+activate}]^7 for Multi-Juggernog [Cost: " + self.jugger_price + "]";
        if(self.can_buy_vulture)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(!self.has_vulture)
                hint += "Press ^3[{+melee}]^7 for Vulture Aid [Cost: " + self.vulture_price + "]";
            else
                hint += "Press ^3[{+melee}]^7 for Upgrade Vulture Aid [Cost: " + self.vulture_price + "]";
        }
        if(self.can_buy_timeslip && (!self.has_timeslip || self.timeslip_level == 1))
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(!self.has_timeslip)
                hint += "Press ^3[{+breath_sprint}]^7 for Timeslip [Cost: " + self.timeslip_price + "]";
            else
                hint += "Press ^3[{+breath_sprint}]^7 for Upgrade Timeslip [Cost: " + self.timeslip_upgrade_price + "]";
        }
        page2_avail = self.can_buy_ethereal_razor || self.can_buy_dam_a_nade || (self.can_buy_guardian_angel && (!self.has_guardian_angel || self.guardian_angel_level == 1));
        if(page2_avail)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Aim ^3[{+speed_throw}]^7 for More";
        }
    }
    return hint;
}

show_multi_juggernog_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_armorvest") || self.is_purchasing)
        return;
    all_jugg_bought = !self.can_buy_multi_jugger
        && !self.can_buy_vulture
        && !self.can_buy_ethereal_razor
        && !self.can_buy_dam_a_nade
        && (self.has_timeslip && self.timeslip_level >= 2)
        && (self.has_guardian_angel && self.guardian_angel_level >= 2);
    if(all_jugg_bought)
        return;
    if(isDefined(self.current_jugger_trigger))
        return;

    hint = self get_jugg_hint_string(self adsButtonPressed());
    if(hint != "")
        self.current_jugger_trigger = self create_trigger_radius(hint, self.original_jugger_machine_location + (0, 0, 30));
    if(!isDefined(self.current_jugger_trigger))
        return;
    self show_jugg_prompt_core(self.current_jugger_trigger);
    if(isDefined(self.current_jugger_trigger))
    {
        self.current_jugger_trigger delete();
        self.current_jugger_trigger = undefined;
    }
}

show_jugg_prompt_core(trigger_var)
{
    was_aiming = self adsButtonPressed();
    while(self isTouching(trigger_var) && self hasPerk("specialty_armorvest") && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            is_aiming = self adsButtonPressed();
            if(is_aiming != was_aiming)
            {
                was_aiming = is_aiming;
                hint = self get_jugg_hint_string(is_aiming);
                trigger_var sethintstring(hint);
            }

            if(is_aiming)
            {
                if(self.can_buy_ethereal_razor && self useButtonPressed() && self.score >= self.ethereal_razor_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_ethereal_razor_purchase();
                        break;
                    }
                }
                else if(self.can_buy_dam_a_nade && self meleeButtonPressed() && self.score >= self.dam_a_nade_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_dam_a_nade_purchase();
                        break;
                    }
                }
                else if(self.can_buy_guardian_angel && !self.has_guardian_angel && self sprintButtonPressed() && self.score >= self.guardian_angel_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_guardian_angel_purchase();
                        break;
                    }
                }
                else if(self.can_buy_guardian_angel && self.has_guardian_angel && self.guardian_angel_level == 1 && self sprintButtonPressed() && self.score >= self.guardian_angel_upgrade_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_guardian_angel_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_ethereal_razor && self.score < self.ethereal_razor_price)
                    || (self meleeButtonPressed() && self.can_buy_dam_a_nade && self.score < self.dam_a_nade_price)
                    || (self sprintButtonPressed() && self.can_buy_guardian_angel && !self.has_guardian_angel && self.score < self.guardian_angel_price)
                    || (self sprintButtonPressed() && self.can_buy_guardian_angel && self.has_guardian_angel && self.guardian_angel_level == 1 && self.score < self.guardian_angel_upgrade_price))
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
            else
            {
                if(self.can_buy_multi_jugger && self useButtonPressed() && self.score >= self.jugger_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_multi_juggernog_purchase();
                        break;
                    }
                }
                else if(self.can_buy_vulture && self meleeButtonPressed() && self.score >= self.vulture_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_vulture_purchase();
                        break;
                    }
                }
                else if(self.can_buy_timeslip && !self.has_timeslip && self sprintButtonPressed() && self.score >= self.timeslip_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_timeslip_purchase();
                        break;
                    }
                }
                else if(self.can_buy_timeslip && self.has_timeslip && self.timeslip_level == 1 && self sprintButtonPressed() && self.score >= self.timeslip_upgrade_price)
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_jugger_trigger = undefined;
                        }
                        self thread process_timeslip_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_multi_jugger && self.score < self.jugger_price)
                    || (self meleeButtonPressed() && self.can_buy_vulture && self.score < self.vulture_price)
                    || (self sprintButtonPressed() && self.can_buy_timeslip && !self.has_timeslip && self.score < self.timeslip_price)
                    || (self sprintButtonPressed() && self.can_buy_timeslip && self.has_timeslip && self.timeslip_level == 1 && self.score < self.timeslip_upgrade_price))
                {
                    if(distance(self.origin, self.original_jugger_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        wait 0.1;
    }
}

get_speedcola_hint_string(is_aiming)
{
    hint = "";
    if(is_aiming)
    {
        if(self.can_buy_cashback && self.cashback_level < 4)
        {
            if(self.cashback_level == 0)
                hint = "Hold ^3[{+activate}]^7 for Cashback Cocktail [Cost: " + self.cashback_price + "]";
            else
                hint = "Hold ^3[{+activate}]^7 for Upgrade Cashback Cocktail [Cost: " + self.cashback_price + "]";
        }
        if(self.can_buy_tactiquilla && self.tactiquilla_level < 2)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(self.tactiquilla_level == 0)
                hint += "Press ^3[{+melee}]^7 for Tactiquilla Sangria [Cost: " + self.tactiquilla_price + "]";
            else
                hint += "Press ^3[{+melee}]^7 for Upgrade Tactiquilla Sangria [Cost: " + self.tactiquilla_upgrade_price + "]";
        }
    }
    else
    {
        if(self.can_buy_pointcrusher)
            hint = "Hold ^3[{+activate}]^7 for Point Crusher [Cost: " + self.pointcrusher_price + "]";
        if(self.can_buy_speedcola)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Multi-Speed Cola [Cost: " + self.speedcola_price + "]";
        }
        if(!self.has_tombstone && self.can_buy_tombstone)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+breath_sprint}]^7 for Tombstone Soda [Cost: " + self.tombstone_price + "]";
        }
        page2_avail = (self.can_buy_cashback && self.cashback_level < 4) || (self.can_buy_tactiquilla && self.tactiquilla_level < 2);
        if(page2_avail)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Aim ^3[{+speed_throw}]^7 for More";
        }
    }
    return hint;
}

show_speedcola_pointcrusher_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_fastreload") || self.is_purchasing)
        return;
    if(!self.can_buy_pointcrusher && !self.can_buy_speedcola && (self.has_tombstone || !self.can_buy_tombstone) && (!self.can_buy_cashback || self.cashback_level >= 4) && (!self.can_buy_tactiquilla || self.tactiquilla_level >= 2))
        return;
    if(isDefined(self.current_speedcola_trigger))
        return;

    hint = self get_speedcola_hint_string(self adsButtonPressed());
    if(hint != "")
        self.current_speedcola_trigger = self create_trigger_radius(hint, self.original_speedcola_machine_location + (0, 0, 30));
    if(!isDefined(self.current_speedcola_trigger))
        return;
    self show_speedcola_prompt_core(self.current_speedcola_trigger);
    if(isDefined(self.current_speedcola_trigger))
    {
        self.current_speedcola_trigger delete();
        self.current_speedcola_trigger = undefined;
    }
}

show_speedcola_prompt_core(trigger_var)
{
    was_aiming = self adsButtonPressed();
    while(self isTouching(trigger_var) && self hasPerk("specialty_fastreload") && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            is_aiming = self adsButtonPressed();
            if(is_aiming != was_aiming)
            {
                was_aiming = is_aiming;
                hint = self get_speedcola_hint_string(is_aiming);
                trigger_var sethintstring(hint);
            }

            if(is_aiming)
            {
                if(self.can_buy_cashback && self.cashback_level < 4 && self useButtonPressed() && self.score >= self.cashback_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_cashback_purchase();
                        break;
                    }
                }
                else if(self.can_buy_tactiquilla && self.tactiquilla_level == 0 && self meleeButtonPressed() && self.score >= self.tactiquilla_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_tactiquilla_purchase();
                        break;
                    }
                }
                else if(self.can_buy_tactiquilla && self.tactiquilla_level == 1 && self meleeButtonPressed() && self.score >= self.tactiquilla_upgrade_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_tactiquilla_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_cashback && self.cashback_level < 4 && self.score < self.cashback_price)
                    || (self meleeButtonPressed() && self.can_buy_tactiquilla && self.tactiquilla_level == 0 && self.score < self.tactiquilla_price)
                    || (self meleeButtonPressed() && self.can_buy_tactiquilla && self.tactiquilla_level == 1 && self.score < self.tactiquilla_upgrade_price))
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed())
                            wait 0.05;
                    }
                }
            }
            else
            {
                if(self.can_buy_pointcrusher && self useButtonPressed() && self.score >= self.pointcrusher_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_speedcola_pointcrusher_purchase();
                        break;
                    }
                }
                else if(self.can_buy_speedcola && self meleeButtonPressed() && self.score >= self.speedcola_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_multi_speedcola_purchase();
                        break;
                    }
                }
                else if(!self.has_tombstone && self.can_buy_tombstone && self sprintButtonPressed() && self.score >= self.tombstone_price)
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_speedcola_trigger = undefined;
                        }
                        self thread process_tombstone_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_pointcrusher && self.score < self.pointcrusher_price)
                    || (self meleeButtonPressed() && self.can_buy_speedcola && self.score < self.speedcola_price)
                    || (self sprintButtonPressed() && !self.has_tombstone && self.can_buy_tombstone && self.score < self.tombstone_price))
                {
                    if(distance(self.origin, self.original_speedcola_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        wait 0.1;
    }
}

get_staminup_hint_string(is_aiming)
{
    hint = "";
    if(is_aiming)
    {
        if(self.can_buy_bandolier_bandit)
        {
            if(self.bandolier_bandit_level == 0)
                hint = "Hold ^3[{+activate}]^7 for Bandolier Bandit [Cost: " + self.bandolier_bandit_price + "]";
            else
                hint = "Hold ^3[{+activate}]^7 for Upgrade Bandolier Bandit [Cost: " + self.bandolier_bandit_price + "]";
        }
        if(!self.has_blood_bullets && self.can_buy_blood_bullets)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Blood Bullets [Cost: " + self.blood_bullets_price + "]";
        }
    }
    else
    {
        if(!self.has_jetpack && self.can_buy_jetpack)
            hint = "Hold ^3[{+activate}]^7 for Exo Suit [Cost: " + self.jetpack_price + "]";
        if(self.can_buy_staminup)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Multi-Stamin-Up [Cost: " + self.staminup_price + "]";
        }
        if(!self.has_nitrogen_cooled && self.can_buy_nitrogen_cooled)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+breath_sprint}]^7 for Nitrogen Cooled [Cost: " + self.nitrogen_cooled_price + "]";
        }
        if(self.can_buy_bandolier_bandit || (!self.has_blood_bullets && self.can_buy_blood_bullets))
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Aim ^3[{+speed_throw}]^7 for More";
        }
    }
    return hint;
}

show_staminup_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_longersprint") || self.is_purchasing)
        return;
    if((self.has_jetpack || !self.can_buy_jetpack) && !self.can_buy_staminup && !self.can_buy_bandolier_bandit && (self.has_blood_bullets || !self.can_buy_blood_bullets) && (self.has_nitrogen_cooled || !self.can_buy_nitrogen_cooled))
        return;
    if(isDefined(self.current_staminup_trigger))
        return;

    hint = self get_staminup_hint_string(self adsButtonPressed());
    if(hint != "")
    {
        trig_pos = self.original_staminup_machine_location + (0, 0, 30);
        if(isDefined(level.upside_down_perk_types) && is_true(level.upside_down_perk_types["staminup"]) && self.original_staminup_machine_location[2] > self.origin[2] + 60)
            trig_pos = (self.original_staminup_machine_location[0], self.original_staminup_machine_location[1], self.origin[2] + 30);
        self.current_staminup_trigger = self create_trigger_radius(hint, trig_pos);
    }
    if(!isDefined(self.current_staminup_trigger))
        return;
    self show_staminup_prompt_core(self.current_staminup_trigger);
    if(isDefined(self.current_staminup_trigger))
    {
        self.current_staminup_trigger delete();
        self.current_staminup_trigger = undefined;
    }
}

show_staminup_prompt_core(trigger_var)
{
    was_aiming = self adsButtonPressed();
    while(self isTouching(trigger_var) && self hasPerk("specialty_longersprint") && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            is_aiming = self adsButtonPressed();
            if(is_aiming != was_aiming)
            {
                was_aiming = is_aiming;
                hint = self get_staminup_hint_string(is_aiming);
                trigger_var sethintstring(hint);
            }

            if(is_aiming)
            {
                if(self.can_buy_bandolier_bandit && self useButtonPressed() && self.score >= self.bandolier_bandit_price)
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_staminup_trigger = undefined;
                        }
                        self thread process_bandolier_bandit_purchase();
                        break;
                    }
                }
                else if(!self.has_blood_bullets && self.can_buy_blood_bullets && self meleeButtonPressed() && self.score >= self.blood_bullets_price)
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_staminup_trigger = undefined;
                        }
                        self thread process_blood_bullets_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_bandolier_bandit && self.score < self.bandolier_bandit_price)
                    || (self meleeButtonPressed() && !self.has_blood_bullets && self.can_buy_blood_bullets && self.score < self.blood_bullets_price))
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed())
                            wait 0.05;
                    }
                }
            }
            else
            {
                if(!self.has_jetpack && self.can_buy_jetpack && self useButtonPressed() && self.score >= self.jetpack_price)
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_staminup_trigger = undefined;
                        }
                        self thread process_staminup_jetpack_purchase();
                        break;
                    }
                }
                else if(self.can_buy_staminup && self meleeButtonPressed() && self.score >= self.staminup_price)
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_staminup_trigger = undefined;
                        }
                        self thread process_multi_staminup_purchase();
                        break;
                    }
                }
                else if(!self.has_nitrogen_cooled && self.can_buy_nitrogen_cooled && self sprintButtonPressed() && self.score >= self.nitrogen_cooled_price)
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_staminup_trigger = undefined;
                        }
                        self thread process_nitrogen_cooled_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && !self.has_jetpack && self.can_buy_jetpack && self.score < self.jetpack_price)
                    || (self meleeButtonPressed() && self.can_buy_staminup && self.score < self.staminup_price)
                    || (self sprintButtonPressed() && !self.has_nitrogen_cooled && self.can_buy_nitrogen_cooled && self.score < self.nitrogen_cooled_price))
                {
                    if(self is_near_perk_machine(self.original_staminup_machine_location, "staminup"))
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        wait 0.1;
    }
}

get_quickrevive_hint_string(is_aiming)
{
    hint = "";
    whos_who_available = !self.has_whos_who && self.can_buy_whos_who && !isDefined(self.e_whos_who_corpse);
    if(is_aiming)
    {
        if(!self.has_fighters_fizz && self.can_buy_fighters_fizz)
            hint = "Hold ^3[{+activate}]^7 for Fighter's Fizz [Cost: " + self.fighters_fizz_price + "]";

        if(!self.has_no_bear_brew && self.can_buy_no_bear_brew)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for No Bear Brew [Cost: " + self.no_bear_brew_price + "]";
        }
        else if(self.has_no_bear_brew && !self.has_no_bear_brew_upgrade && self.can_buy_no_bear_brew_upgrade)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Upgrade No Bear Brew [Cost: " + self.no_bear_brew_upgrade_price + "]";
        }

        if(self.can_buy_pack_a_box && self.pack_a_box_level < 5)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(self.pack_a_box_level == 0)
                hint += "Press ^3[{+breath_sprint}]^7 for Pack-A-Box [Cost: " + self.pack_a_box_price + "]";
            else
                hint += "Press ^3[{+breath_sprint}]^7 for Upgrade Pack-A-Box [Cost: " + self.pack_a_box_price + "]";
        }
    }
    else
    {
        if(!self.has_muscle_milk && self.can_buy_muscle_milk)
            hint = "Hold ^3[{+activate}]^7 for Muscle Milk [Cost: " + self.muscle_milk_price + "]";
        if(whos_who_available)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Who's Who [Cost: " + self.whos_who_price + "]";
        }
        if(self.can_buy_repairman)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(self.repairman_level == 0)
                hint += "Press ^3[{+breath_sprint}]^7 for Repairman Rum [Cost: " + self.repairman_price + "]";
            else
                hint += "Press ^3[{+breath_sprint}]^7 for Upgrade Repairman Rum [Cost: " + self.repairman_price + "]";
        }

        page2_avail = (!self.has_fighters_fizz && self.can_buy_fighters_fizz)
            || (!self.has_no_bear_brew && self.can_buy_no_bear_brew)
            || (self.has_no_bear_brew && !self.has_no_bear_brew_upgrade && self.can_buy_no_bear_brew_upgrade)
            || (self.can_buy_pack_a_box && self.pack_a_box_level < 5);
        if(page2_avail)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Aim ^3[{+speed_throw}]^7 for More";
        }
    }
    return hint;
}

show_muscle_milk_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_quickrevive") || self.is_purchasing)
        return;
    all_qr_bought = (self.has_muscle_milk || !self.can_buy_muscle_milk)
        && (self.has_whos_who || !self.can_buy_whos_who)
        && (self.has_fighters_fizz || !self.can_buy_fighters_fizz)
        && ((self.has_no_bear_brew && self.has_no_bear_brew_upgrade) || (!self.can_buy_no_bear_brew && !self.can_buy_no_bear_brew_upgrade))
        && (self.pack_a_box_level >= 5 || !self.can_buy_pack_a_box)
        && !self.can_buy_repairman;
    if(all_qr_bought)
        return;
    if(isDefined(self.current_quickrevive_trigger))
        return;

    hint = self get_quickrevive_hint_string(self adsButtonPressed());
    if(hint != "")
        self.current_quickrevive_trigger = self create_trigger_radius(hint, self.original_quickrevive_machine_location + (0, 0, 30));
    if(!isDefined(self.current_quickrevive_trigger))
        return;
    self show_quickrevive_prompt_core(self.current_quickrevive_trigger);
    if(isDefined(self.current_quickrevive_trigger))
    {
        self.current_quickrevive_trigger delete();
        self.current_quickrevive_trigger = undefined;
    }
}

show_quickrevive_prompt_core(trigger_var)
{
    last_hint = "";
    while(self isTouching(trigger_var) && self hasPerk("specialty_quickrevive") && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            is_aiming = self adsButtonPressed();
            hint = self get_quickrevive_hint_string(is_aiming);
            if(hint != last_hint)
            {
                last_hint = hint;
                trigger_var sethintstring(hint);
            }

            if(is_aiming)
            {
                if(!self.has_fighters_fizz && self.can_buy_fighters_fizz && self useButtonPressed() && self.score >= self.fighters_fizz_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_fighters_fizz_purchase();
                        break;
                    }
                }
                else if(!self.has_no_bear_brew && self.can_buy_no_bear_brew && self meleeButtonPressed() && self.score >= self.no_bear_brew_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_no_bear_brew_purchase();
                        break;
                    }
                }
                else if(self.has_no_bear_brew && !self.has_no_bear_brew_upgrade && self.can_buy_no_bear_brew_upgrade && self meleeButtonPressed() && self.score >= self.no_bear_brew_upgrade_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_no_bear_brew_purchase();
                        break;
                    }
                }
                else if(self.can_buy_pack_a_box && self.pack_a_box_level < 5 && self sprintButtonPressed() && self.score >= self.pack_a_box_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_pack_a_box_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && !self.has_fighters_fizz && self.can_buy_fighters_fizz && self.score < self.fighters_fizz_price)
                    || (self meleeButtonPressed() && !self.has_no_bear_brew && self.can_buy_no_bear_brew && self.score < self.no_bear_brew_price)
                    || (self meleeButtonPressed() && self.has_no_bear_brew && !self.has_no_bear_brew_upgrade && self.can_buy_no_bear_brew_upgrade && self.score < self.no_bear_brew_upgrade_price)
                    || (self sprintButtonPressed() && self.can_buy_pack_a_box && self.pack_a_box_level < 5 && self.score < self.pack_a_box_price))
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
            else
            {
                if(!self.has_muscle_milk && self.can_buy_muscle_milk && self useButtonPressed() && self.score >= self.muscle_milk_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_muscle_milk_purchase();
                        break;
                    }
                }
                else if(!self.has_whos_who && !isDefined(self.e_whos_who_corpse) && self.can_buy_whos_who && self meleeButtonPressed() && self.score >= self.whos_who_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_whos_who_purchase();
                        break;
                    }
                }
                else if(self.can_buy_repairman && self sprintButtonPressed() && self.score >= self.repairman_price)
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_quickrevive_trigger = undefined;
                        }
                        self thread process_repairman_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && !self.has_muscle_milk && self.can_buy_muscle_milk && self.score < self.muscle_milk_price)
                    || (self meleeButtonPressed() && !self.has_whos_who && self.can_buy_whos_who && self.score < self.whos_who_price)
                    || (self sprintButtonPressed() && self.can_buy_repairman && self.score < self.repairman_price))
                {
                    if(distance(self.origin, self.original_quickrevive_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        wait 0.1;
    }
}

get_doubletap_hint_string(is_aiming)
{
    hint = "";
    if(is_aiming)
    {
        if(self.can_buy_doubletap_1)
            hint = "Hold ^3[{+activate}]^7 for Multi-Double Tap 1.0 [Cost: " + self.doubletap_1_price + "]";
        if(self.can_buy_vigor_rush)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(!self.has_vigor_rush)
                hint += "Press ^3[{+melee}]^7 for Vigor Rush [Cost: " + self.vigor_rush_price + "]";
            else
                hint += "Press ^3[{+melee}]^7 for Upgrade Vigor Rush [Cost: " + self.vigor_rush_price + "]";
        }
    }
    else
    {
        if(self.can_buy_punchcola)
            hint = "Hold ^3[{+activate}]^7 for Punch-a-Cola [Cost: " + self.punchcola_price + "]";
        if(!self.has_winters_wail && self.can_buy_winters_wail)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Press ^3[{+melee}]^7 for Winter's Wail [Cost: " + self.winters_wail_price + "]";
        }
        if(self.can_buy_crusaders_ale)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            if(!self.has_crusaders_ale)
                hint += "Press ^3[{+breath_sprint}]^7 for Crusaders Ale [Cost: " + self.crusaders_price + "]";
            else
                hint += "Press ^3[{+breath_sprint}]^7 for Upgrade Crusaders Ale [Cost: " + self.crusaders_price + "]";
        }
        if(self.can_buy_doubletap_1 || self.can_buy_vigor_rush)
        {
            if(hint != "")
                hint += " ^1|^7 ";
            hint += "Aim ^3[{+speed_throw}]^7 for More";
        }
    }
    return hint;
}

show_punchcola_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(!self hasPerk("specialty_rof") || self.is_purchasing)
        return;
    if(!self.can_buy_punchcola && (self.has_winters_wail || !self.can_buy_winters_wail) && !self.can_buy_crusaders_ale && !self.can_buy_doubletap_1 && !self.can_buy_vigor_rush)
        return;
    if(isDefined(self.current_doubletap_trigger))
        return;

    hint = self get_doubletap_hint_string(self adsButtonPressed());
    if(hint != "")
        self.current_doubletap_trigger = self create_trigger_radius(hint, self.original_doubletap_machine_location + (0, 0, 30));
    if(!isDefined(self.current_doubletap_trigger))
        return;
    self show_doubletap_prompt_core(self.current_doubletap_trigger);
    if(isDefined(self.current_doubletap_trigger))
    {
        self.current_doubletap_trigger delete();
        self.current_doubletap_trigger = undefined;
    }
}

show_doubletap_prompt_core(trigger_var)
{
    was_aiming = self adsButtonPressed();
    while(self isTouching(trigger_var) && self hasPerk("specialty_rof") && !self.machine_is_in_use && !self.is_purchasing)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            is_aiming = self adsButtonPressed();
            if(is_aiming != was_aiming)
            {
                was_aiming = is_aiming;
                hint = self get_doubletap_hint_string(is_aiming);
                trigger_var sethintstring(hint);
            }

            if(is_aiming)
            {
                if(self.can_buy_doubletap_1 && self useButtonPressed() && self.score >= self.doubletap_1_price)
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_doubletap_trigger = undefined;
                        }
                        self thread process_doubletap_1_purchase();
                        break;
                    }
                }
                else if(self.can_buy_vigor_rush && self meleeButtonPressed() && self.score >= self.vigor_rush_price)
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_doubletap_trigger = undefined;
                        }
                        self thread process_vigor_rush_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_doubletap_1 && self.score < self.doubletap_1_price)
                    || (self meleeButtonPressed() && self.can_buy_vigor_rush && self.score < self.vigor_rush_price))
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed())
                            wait 0.05;
                    }
                }
            }
            else
            {
                if(self.can_buy_punchcola && self useButtonPressed() && self.score >= self.punchcola_price)
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_doubletap_trigger = undefined;
                        }
                        self thread process_punchcola_purchase();
                        break;
                    }
                }
                else if(!self.has_winters_wail && self.can_buy_winters_wail && self meleeButtonPressed() && self.score >= self.winters_wail_price)
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_doubletap_trigger = undefined;
                        }
                        self thread process_winters_wail_purchase();
                        break;
                    }
                }
                else if(self.can_buy_crusaders_ale && self sprintButtonPressed() && self.score >= self.crusaders_price)
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        if(isDefined(trigger_var))
                        {
                            trigger_var delete();
                            self.current_doubletap_trigger = undefined;
                        }
                        self thread process_crusaders_ale_purchase();
                        break;
                    }
                }
                else if((self useButtonPressed() && self.can_buy_punchcola && self.score < self.punchcola_price)
                    || (self meleeButtonPressed() && !self.has_winters_wail && self.can_buy_winters_wail && self.score < self.winters_wail_price)
                    || (self sprintButtonPressed() && self.can_buy_crusaders_ale && self.score < self.crusaders_price))
                {
                    if(distance(self.origin, self.original_doubletap_machine_location) <= 70)
                    {
                        self playsound("evt_perk_deny");
                        self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                        while(self useButtonPressed() || self meleeButtonPressed() || self sprintButtonPressed())
                            wait 0.05;
                    }
                }
            }
        }
        wait 0.1;
    }
}

show_doubletap_buy_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(self hasPerk("specialty_rof") || self.is_purchasing)
        return;
    
    if(isDefined(self.buy_doubletap_trigger))
        return;

    if(!isDefined(level.tomb_doubletap_origin)) return;

    self.buy_doubletap_trigger = spawn("trigger_radius", level.tomb_doubletap_origin, 1, 100, 128);
    self.buy_doubletap_trigger setcursorhint("HINT_NOICON");
    self.buy_doubletap_trigger sethintstring("Hold ^3[{+activate}]^7 for Double Tap [Cost: 2000]");
    self.buy_doubletap_trigger setinvisibletoall();
    self.buy_doubletap_trigger setvisibletoplayer(self);
        
    self show_buy_prompt_core(self.buy_doubletap_trigger, "specialty_rof", 2000, level.tomb_doubletap_origin, ::process_doubletap_buy);
    
    if(isDefined(self.buy_doubletap_trigger))
    {
        self.buy_doubletap_trigger delete();
        self.buy_doubletap_trigger = undefined;
    }
}

show_staminup_buy_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(self hasPerk("specialty_longersprint") || self.is_purchasing)
        return;
    
    if(isDefined(self.buy_staminup_trigger))
        return;

    if(!isDefined(level.prison_staminup_origin)) return;

    self.buy_staminup_trigger = spawn("trigger_radius", level.prison_staminup_origin, 1, 100, 128);
    self.buy_staminup_trigger setcursorhint("HINT_NOICON");
    self.buy_staminup_trigger sethintstring("Hold ^3[{+activate}]^7 for Stamin-Up [Cost: 2000]");
    self.buy_staminup_trigger setinvisibletoall();
    self.buy_staminup_trigger setvisibletoplayer(self);
        
    self show_buy_prompt_core(self.buy_staminup_trigger, "specialty_longersprint", 2000, level.prison_staminup_origin, ::process_staminup_buy);
    
    if(isDefined(self.buy_staminup_trigger))
    {
        self.buy_staminup_trigger delete();
        self.buy_staminup_trigger = undefined;
    }
}

process_doubletap_buy()
{
    self process_perk_purchase("specialty_rof", 2000, level.tomb_doubletap_origin, "zombie_perk_bottle_doubletap", undefined, true);
    self maps\mp\zombies\_zm_perks::give_perk( "specialty_rof" );
    self.last_doubletap_purchase_time = GetTime();
    self notify("perk_acquired");
}

process_staminup_buy()
{
    self process_perk_purchase("specialty_longersprint", 2000, level.prison_staminup_origin, level.staminup_bottle, undefined, true);
    self maps\mp\zombies\_zm_perks::give_perk( "specialty_longersprint" );
    self.last_staminup_purchase_time = GetTime();
    self notify("perk_acquired");
    self iprintln("^2Stamin-Up Acquired!\n^1If you do not see the icon, it's because Mob of the Dead does not have one for it.");
}

show_quickrevive_buy_prompt()
{
    self endon("disconnect");
    self endon("death");
    if(self hasPerk("specialty_quickrevive") || self.is_purchasing)
        return;
    
    if(isDefined(self.buy_quickrevive_trigger))
        return;

    if(!isDefined(level.prison_quickrevive_origin)) return;

    qr_cost = 1500;
    if(is_true(level.is_solo) || getplayers().size <= 1)
        qr_cost = 500;

    self.buy_quickrevive_trigger = spawn("trigger_radius", level.prison_quickrevive_origin, 1, 100, 128);
    self.buy_quickrevive_trigger setcursorhint("HINT_NOICON");
    self.buy_quickrevive_trigger sethintstring("Hold ^3[{+activate}]^7 for Quick Revive [Cost: " + qr_cost + "]");
    self.buy_quickrevive_trigger setinvisibletoall();
    self.buy_quickrevive_trigger setvisibletoplayer(self);
        
    self show_buy_prompt_core(self.buy_quickrevive_trigger, "specialty_quickrevive", qr_cost, level.prison_quickrevive_origin, ::process_quickrevive_buy);
    
    if(isDefined(self.buy_quickrevive_trigger))
    {
        self.buy_quickrevive_trigger delete();
        self.buy_quickrevive_trigger = undefined;
    }
}

process_quickrevive_buy()
{
    qr_cost = 1500;
    if(is_true(level.is_solo) || getplayers().size <= 1)
        qr_cost = 500;
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", qr_cost, level.prison_quickrevive_origin, bottle, undefined, true);
    self maps\mp\zombies\_zm_perks::give_perk( "specialty_quickrevive" );
    self.last_quickrevive_purchase_time = GetTime();
    self notify("perk_acquired");
    self iprintln("^2Quick Revive Acquired!\n^1If you do not see the icon, it's because Mob of the Dead does not have one for it.");
}

process_perk_purchase(perk_name, price, machine_location, bottle_name, additional_condition, allow_new_purchase)
{
    if(self.is_purchasing)
        return;

    if(!isDefined(allow_new_purchase))
        allow_new_purchase = false;

    if(!allow_new_purchase && !(self hasPerk(perk_name)))
        return;
    
    if(isDefined(additional_condition) && additional_condition)
        return;
    
    if(!isDefined(machine_location) || !self is_near_perk_machine(machine_location, perk_name))
        return;
    
    self.is_purchasing = true;
    self.machine_is_in_use = true;
    self playsound("zmb_cha_ching");
    self.score -= price;
    level notify("spent_points", self, price);
    
    self allowProne(false);
    self allowSprint(false);
    self disableOffhandWeapons();
    self disableWeaponCycling();
    
    weapona = self getCurrentWeapon();
    self giveWeapon(bottle_name);
    self switchToWeapon(bottle_name);
    self waittill("weapon_change_complete");
    
    self enableOffhandWeapons();
    self enableWeaponCycling();
    self takeWeapon(bottle_name);
    self switchToWeapon(weapona);
    
    self maps\mp\zombies\_zm_audio::playerexert("burp");
    self setBlur(4, 0.1);
    wait 0.1;
    self setBlur(0, 0.1);
    self allowProne(true);
    self allowSprint(true);
    
    wait 0.5;
    self.machine_is_in_use = false;
    self.is_purchasing = false;
}

process_multi_mule_kick_purchase()
{
    self process_perk_purchase("specialty_additionalprimaryweapon", self.mule_kick_price, self.original_mule_kick_machine_location, "zombie_perk_bottle_additionalprimaryweapon");
    self.weapon_limit_counter++;
    self.multi_mule_kick_counter++;
    self.mule_kick_price = self.starting_mule_kick_price * self.multi_mule_kick_counter;
    self.last_mule_kick_purchase_time = GetTime();
    self iprintln("^1Mule Kick Level " + self.multi_mule_kick_counter + "\n^2Weapon Limit increased to " + self.weapon_limit_counter);
}

process_multi_juggernog_purchase()
{
    self process_perk_purchase("specialty_armorvest", self.jugger_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg");
    self.maxhealth += 150;
    self.health = self.maxhealth;
    self.multi_juggernog_counter++;
    self.jugger_price = self.starting_jugger_price * self.multi_juggernog_counter;
    self.last_jugger_purchase_time = GetTime();
    self.hits_counter = int(self.maxhealth / 50);
    self iprintln("^1Juggernog Level " + self.multi_juggernog_counter + "\n^2Health increased to " + self.maxhealth + "\n^8Now you resist " + self.hits_counter + " Hits!");
}

process_vulture_purchase()
{
    self process_perk_purchase("specialty_armorvest", self.vulture_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg");
    self.has_vulture = true;
    if(!isDefined(self.vulture_level))
        self.vulture_level = 0;
    self.vulture_level++;
    self.vulture_price = 3000 * self.vulture_level;
    self.last_jugger_purchase_time = GetTime();
    self thread monitor_vulture_stink_shared();

    pts_mult = (self.vulture_level <= 1) ? 5 : (10 * (self.vulture_level - 1));
    self iprintln("^2Vulture Aid Level " + self.vulture_level + "!\n^3Points Drops: x" + pts_mult + " | Ammo Drops: +10 percent reserves!\n^1Stand inside green stink clouds with your team to make zombies ignore you!");
}

vulture_zombie_death()
{
    if(isDefined(self.attacker) && isPlayer(self.attacker))
    {
        self.attacker notify("zombie_killed_by_player", self);
        if(self.attacker.has_vulture)
        {
            if(randomint(100) < 30)
                self.attacker thread vulture_drop(self.origin);
        }
    }
}

vulture_drop_cleanup_watcher(owner, drop)
{
    drop endon("death");
    owner waittill_any("death", "disconnect");
    if(isDefined(drop))
        drop delete();
}

vulture_drop(v_origin)
{
    self endon("disconnect");
    self endon("death");

    drop = spawn("script_model", v_origin + (0, 0, 15));
    drop setmodel("tag_origin");

    roll = randomint(100);

    if(roll >= 90)
    {
        drop.stink_active = true;
        level.vulture_stink_clouds[level.vulture_stink_clouds.size] = drop;

        for(i = 0; i < 30; i++)
        {
            if(!isDefined(drop))
                break;
            playfxontag(level._effect["poltergeist"], drop, "tag_origin");
            wait 0.75;
        }

        if(isDefined(drop))
        {
            drop.stink_active = false;
            arrayremovevalue(level.vulture_stink_clouds, drop, 0);
            drop delete();
        }
        else
        {
            arrayremovevalue(level.vulture_stink_clouds, undefined, 0);
        }
        return;
    }

    drop.is_ammo = roll < 40;
    drop setinvisibletoall();
    drop setvisibletoplayer(self);
    drop thread vulture_drop_cleanup_watcher(self, drop);
    wait_network_frame();

    if(!isDefined(drop) || !isDefined(self))
    {
        if(isDefined(drop))
            drop delete();
        return;
    }

    playfxontag(level._effect["powerup_on"], drop, "tag_origin");

    for(i = 0; i < 80; i++)
    {
        if(!isDefined(drop))
            return;

        if(distanceSquared(self.origin, drop.origin) < 2304) // ~48 units pickup radius
        {
            playfx(level._effect["powerup_grabbed"], drop.origin);
            if(drop.is_ammo)
            {
                if(getDvar("mapname") == "zm_buried")
                {
                    self playsoundtoplayer("zmb_vulture_drop_pickup_ammo", self);
                }
                else
                {
                    self playsoundtoplayer("zmb_weap_wall", self);
                }

                self vulture_give_ammo();
            }
            else
            {
                if(getDvar("mapname") == "zm_buried")
                {
                    self playsoundtoplayer("zmb_vulture_drop_pickup_money", self);
                }
                else
                {
                    self playsoundtoplayer("zmb_cha_ching", self);
                }

                v_lvl = (isDefined(self.vulture_level) && self.vulture_level > 0) ? self.vulture_level : 1;
                v_mult = (v_lvl <= 1) ? 5 : (10 * (v_lvl - 1));
                points = randomintrange(1, 6) * 10 * v_mult;

                pc_mult = 1;
                if(isDefined(self.point_multiplier) && self.point_multiplier > 1)
                    pc_mult = self.point_multiplier;
                else if(isDefined(self.multi_pointcrusher_counter) && self.multi_pointcrusher_counter > 0)
                    pc_mult = self.multi_pointcrusher_counter + 1;

                points = points * pc_mult;
                self maps\mp\zombies\_zm_score::add_to_player_score(points);
                self.pers["score"] = self.score;
            }
            break;
        }
        wait 0.15;
    }

    if(isDefined(drop))
        drop delete();
}

bandolier_skip_weapon(weap)
{
    if(!isDefined(weap) || weap == "none")
        return true;
    if(isdefined(level.zombie_include_equipment) && isdefined(level.zombie_include_equipment[weap]))
        return true;
    if(isdefined(level.zombie_weapons_no_max_ammo) && isdefined(level.zombie_weapons_no_max_ammo[weap]))
        return true;
    if(is_offhand_weapon(weap) || is_placeable_mine(weap) || is_equipment(weap) || maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(weap))
        return true;
    return false;
}

bandolier_get_vanilla_stock(weap)
{
    if(!isDefined(weap) || weap == "none")
        return 0;

    if(!isDefined(level.weapon_true_max_stock))
        level.weapon_true_max_stock = [];

    best = 0;
    if(isDefined(level.weapon_true_max_stock[weap]) && level.weapon_true_max_stock[weap] > 0)
        best = level.weapon_true_max_stock[weap];

    // weaponmaxammo() reflects native or mod-edited (.ff weapon asset) maximum reserve stock.
    // Do NOT use weaponstartammo() when weaponmaxammo() is valid: weapons like m1911_upgraded_zm
    // have startAmmo (56) > maxAmmo (50) because startAmmo includes the clip.
    val = weaponmaxammo(weap);
    if(isDefined(val) && val > best)
        best = val;

    if(best <= 0)
    {
        start_val = weaponstartammo(weap);
        if(isDefined(start_val) && start_val > best)
            best = start_val;
    }

    if(isPlayer(self) && self hasWeapon(weap))
    {
        cur_stock = self getweaponammostock(weap);
        if(isDefined(cur_stock) && cur_stock > best)
            best = cur_stock;
    }

    if(best <= 0)
    {
        if(weap == "m1911_zm")
            best = 80;
        else if(weap == "m1911_upgraded_zm")
            best = 50;
        else if(weap == "raygun_mark2_upgraded_zm")
            best = 201;
    }

    if(best > 0)
        level.weapon_true_max_stock[weap] = best;

    return best;
}

bandolier_get_stash_max(weap)
{
    vanilla_max = self bandolier_get_vanilla_stock(weap);
    if(!isDefined(vanilla_max) || vanilla_max <= 0)
        return 0;

    bonus = int(vanilla_max * (0.20 * self.bandolier_bandit_level));
    if(bonus < 1)
        bonus = self.bandolier_bandit_level;
    return bonus;
}

bandolier_hud_create()
{
    self notify("bandolier_hud_recreated");

    if(isDefined(self.bandolier_hud))
    {
        self.bandolier_hud destroy();
        self.bandolier_hud = undefined;
    }

    hud = newclienthudelem(self);
    hud.alignx = "right";
    hud.aligny = "bottom";
    hud.horzalign = "user_right";
    hud.vertalign = "user_bottom";
    hud.x = -25;
    hud.y = -62;
    hud.font = "default";
    hud.fontscale = 1.3;
    hud.color = (1, 0.85, 0.2);
    hud.alpha = 0;
    hud.foreground = true;
    hud.hidewhendead = true;
    hud.hidewheninmenu = true;

    self.bandolier_hud = hud;
    self thread bandolier_hud_cleanup_watcher();
    return hud;
}

bandolier_hud_cleanup_watcher()
{
    self endon("bandolier_hud_recreated");
    self waittill_either("death", "disconnect");
    if(isDefined(self.bandolier_hud))
    {
        self.bandolier_hud destroy();
        self.bandolier_hud = undefined;
    }
}

bandolier_hud_update(cur_active_weap)
{
    if(!isDefined(self.bandolier_hud))
        return;

    if(!is_true(self.has_bandolier_bandit) || !isAlive(self) || self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
    {
        self.bandolier_hud.alpha = 0;
        return;
    }

    if(!isDefined(cur_active_weap) || self bandolier_skip_weapon(cur_active_weap))
    {
        self.bandolier_hud.alpha = 0;
        return;
    }

    stash = 0;
    if(isDefined(self.bandolier_stash) && isDefined(self.bandolier_stash[cur_active_weap]))
        stash = self.bandolier_stash[cur_active_weap];

    if(stash > 0)
    {
        if(!isDefined(self.bandolier_last_stash) || self.bandolier_last_stash != stash)
        {
            self.bandolier_last_stash = stash;
            self.bandolier_hud settext("^3[+" + stash + "]");
        }
        self.bandolier_hud.alpha = 1;
    }
    else
    {
        self.bandolier_hud.alpha = 0;
        self.bandolier_last_stash = 0;
    }
}

vulture_give_ammo()
{
    weapon = self getCurrentWeapon();
    if(!isDefined(weapon) || weapon == "none" || is_offhand_weapon(weapon) || is_placeable_mine(weapon) || is_equipment(weapon) || maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(weapon))
    {
        primaries = self getWeaponsListPrimaries();
        if(isDefined(primaries) && primaries.size > 0)
            weapon = primaries[0];
        else
            return;
    }

    heat_val = self isweaponoverheating(1, weapon);
    fuel_total = weaponfuellife(weapon);
    if(isDefined(heat_val) && heat_val > 0)
    {
        cool_amt = max(2, int(heat_val * 0.10));
        is_overheated = self isweaponoverheating();
        self setweaponoverheating(is_overheated, max(0, heat_val - cool_amt));
        return;
    }
    if(isDefined(fuel_total) && fuel_total > 0)
    {
        fuel_used = self getweaponammofuel(weapon);
        if(isDefined(fuel_used) && fuel_used > 0)
        {
            refund = max(1, int(fuel_total * 0.10));
            self setweaponammofuel(weapon, max(0, fuel_used - refund));
            return;
        }
    }

    current = self getweaponammostock(weapon);
    native_max = weaponmaxammo(weapon);
    if(isDefined(native_max) && native_max > 0 && !is_true(level.bandolier_true_max_probed[weapon]))
    {
        self bandolier_probe_true_max(weapon, current, native_max);
        current = self getweaponammostock(weapon);
    }

    base_max = self bandolier_get_vanilla_stock(weapon);
    stash_max = 0;
    if(is_true(self.has_bandolier_bandit))
        stash_max = self bandolier_get_stash_max(weapon);

    current_stash = 0;
    if(isDefined(self.bandolier_stash) && isDefined(self.bandolier_stash[weapon]))
        current_stash = self.bandolier_stash[weapon];

    if((base_max <= 0 || current >= base_max) && current_stash >= stash_max)
    {
        primaries = self getWeaponsListPrimaries();
        found = false;
        if(isDefined(primaries))
        {
            foreach(p_weap in primaries)
            {
                if(p_weap != weapon && !is_offhand_weapon(p_weap) && !is_placeable_mine(p_weap) && !is_equipment(p_weap))
                {
                    p_cur = self getweaponammostock(p_weap);
                    p_nat = weaponmaxammo(p_weap);
                    if(isDefined(p_nat) && p_nat > 0 && !is_true(level.bandolier_true_max_probed[p_weap]))
                    {
                        self bandolier_probe_true_max(p_weap, p_cur, p_nat);
                        p_cur = self getweaponammostock(p_weap);
                    }

                    p_base = self bandolier_get_vanilla_stock(p_weap);
                    p_stash_max = 0;
                    if(is_true(self.has_bandolier_bandit))
                        p_stash_max = self bandolier_get_stash_max(p_weap);
                    p_stash = 0;
                    if(isDefined(self.bandolier_stash) && isDefined(self.bandolier_stash[p_weap]))
                        p_stash = self.bandolier_stash[p_weap];

                    if((p_base > 0 && p_cur < p_base) || (p_stash < p_stash_max))
                    {
                        weapon = p_weap;
                        native_max = p_nat;
                        base_max = p_base;
                        current = p_cur;
                        stash_max = p_stash_max;
                        current_stash = p_stash;
                        found = true;
                        break;
                    }
                }
            }
        }
        if(!found)
            return;
    }

    if(!isDefined(native_max) || native_max <= 0)
        native_max = base_max;

    bonus = int(base_max * 0.10);
    if(bonus < 1)
        bonus = 1;

    if(isDefined(self.bandolier_debt) && isDefined(self.bandolier_debt[weapon]) && self.bandolier_debt[weapon] > 0)
    {
        if(bonus >= self.bandolier_debt[weapon])
        {
            bonus -= self.bandolier_debt[weapon];
            self.bandolier_debt[weapon] = 0;
        }
        else
        {
            self.bandolier_debt[weapon] -= bonus;
            bonus = 0;
        }
        if(bonus <= 0)
            return;
    }

    if(base_max > 0 && current < base_max)
    {
        added = self bandolier_try_add_stock(weapon, bonus, base_max, native_max);
        stock_after = self getweaponammostock(weapon);

        if(isDefined(self.bandolier_prev_stock))
            self.bandolier_prev_stock[weapon] = stock_after;

        overflow = bonus - added;
        if(overflow > 0 && stash_max > 0 && current_stash < stash_max)
        {
            if(!isDefined(self.bandolier_stash))
                self.bandolier_stash = [];
            self.bandolier_stash[weapon] = int(min(stash_max, current_stash + overflow));
        }
    }
    else if(base_max <= 0 && self getfractionmaxammo(weapon) < 1.0)
    {
        stock_before = self getweaponammostock(weapon);
        self setweaponammostock(weapon, stock_before + 1);
        stock_after = self getweaponammostock(weapon);
        if(isDefined(self.bandolier_prev_stock))
            self.bandolier_prev_stock[weapon] = stock_after;
    }
    else if(stash_max > 0 && current_stash < stash_max)
    {
        if(!isDefined(self.bandolier_stash))
            self.bandolier_stash = [];
        self.bandolier_stash[weapon] = int(min(stash_max, current_stash + bonus));
    }

    self bandolier_hud_update(self getCurrentWeapon());
}

player_should_be_ignored()
{
    if(isDefined(self.zombie_vars) && isDefined(self.zombie_vars["zombie_powerup_zombie_blood_on"]) && self.zombie_vars["zombie_powerup_zombie_blood_on"])
        return true;
    if(isDefined(self.afterlife) && self.afterlife)
        return true;
    if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        return true;
    if(is_true(self.is_zombie))
        return true;
    return false;
}

monitor_vulture_stink_shared()
{
    self endon("disconnect");
    self endon("death");
    self notify("vulture_stink_shared_singleton");
    self endon("vulture_stink_shared_singleton");

    was_inside = false;

    for(;;)
    {
        inside = false;
        if(isAlive(self) && self.sessionstate != "spectator" && !self player_should_be_ignored() && isDefined(level.vulture_stink_clouds) && level.vulture_stink_clouds.size > 0)
        {
            foreach(cloud in level.vulture_stink_clouds)
            {
                if(isDefined(cloud) && isDefined(cloud.stink_active) && cloud.stink_active && distance2d(self.origin, cloud.origin) < 115 && abs(self.origin[2] - cloud.origin[2]) < 120)
                {
                    inside = true;
                    break;
                }
            }
        }

        if(inside)
        {
            self.vulture_stink_active = true;
            self.ignoreme = 1;
            zombies = getAiArray(level.zombie_team);
            foreach(z in zombies)
            {
                if(isDefined(z) && isDefined(z.favoriteenemy) && z.favoriteenemy == self)
                {
                    z.favoriteenemy = undefined;
                    z notify("stop_find_flesh");
                    z notify("zombie_acquire_enemy");

                    target_loc = undefined;
                    if(isDefined(level.enemy_dog_locations) && level.enemy_dog_locations.size > 0)
                    {
                        rand_idx = randomint(level.enemy_dog_locations.size);
                        target_loc = level.enemy_dog_locations[rand_idx].origin;
                    }
                    else
                    {
                        target_loc = z.origin + (randomfloatrange(-300, 300), randomfloatrange(-300, 300), 0);
                    }

                    z setgoalpos(target_loc);
                    z.stopped_by_stink = true;
                }
            }
        }
        else if(was_inside)
        {
            self.vulture_stink_active = false;
            if(!self player_should_be_ignored())
                self.ignoreme = 0;
            zombies = getAiArray(level.zombie_team);
            foreach(z in zombies)
            {
                if(isDefined(z) && isDefined(z.stopped_by_stink))
                {
                    z.stopped_by_stink = undefined;
                    z notify("stop_find_flesh");
                    z notify("zombie_acquire_enemy");
                    z thread maps\mp\zombies\_zm_ai_basic::find_flesh();
                }
            }
        }

        was_inside = inside;
        wait 0.2;
    }
}

process_speedcola_pointcrusher_purchase()
{
    self process_perk_purchase("specialty_fastreload", self.pointcrusher_price, self.original_speedcola_machine_location, "zombie_perk_bottle_sleight");
    self.multi_pointcrusher_counter++;
    self.point_multiplier = self.multi_pointcrusher_counter + 1;
    self.pointcrusher_price = self.starting_pointcrusher_price * self.point_multiplier;
    self.last_speedcola_purchase_time = GetTime();
    self iprintln("^1Point Crusher Level " + self.multi_pointcrusher_counter + "\n^2Points Multiplier increased to x" + self.point_multiplier);
}

process_multi_speedcola_purchase()
{
    self process_perk_purchase("specialty_fastreload", self.speedcola_price, self.original_speedcola_machine_location, "zombie_perk_bottle_sleight");
    self.multi_speedcola_counter++;
    self.speedcola_price = self.starting_speedcola_price * (self.multi_speedcola_counter + 1);
    self.last_speedcola_purchase_time = GetTime();

    base_mult = 0.5;
    if(isDefined(level.default_weap_reload_mult) && level.default_weap_reload_mult > 0.0)
        base_mult = level.default_weap_reload_mult;

    mult = base_mult / (1.0 + (0.20 * self.multi_speedcola_counter));
    if(mult < 0.05)
        mult = 0.05;

    self setclientdvar("perk_weapReloadMultiplier", "" + mult);
    setdvar("perk_weapReloadMultiplier", mult);

    self iprintln("^2Speed Cola Level " + self.multi_speedcola_counter + "\n^2Reload Speed increased by +20 percent\n^3Total Reload Speed: +" + (self.multi_speedcola_counter * 20) + " percent faster!");
}

process_cashback_purchase()
{
    price = self.cashback_price;
    self process_perk_purchase("specialty_fastreload", price, self.original_speedcola_machine_location, "zombie_perk_bottle_sleight");
    self.has_cashback = true;
    self.cashback_level++;
    self.last_speedcola_purchase_time = GetTime();
    if(self.cashback_level == 1)
    {
        self.cashback_price = 2000;
        self iprintln("^2Cashback Cocktail Level 1!\n^3+20 percent cash back on all purchases (Total: 20 percent)!");
    }
    else if(self.cashback_level == 2)
    {
        self.cashback_price = 2000;
        self iprintln("^2Cashback Cocktail Level 2!\n^3+15 percent bonus (Total: 35 percent cash back on all purchases)!");
    }
    else if(self.cashback_level == 3)
    {
        self.cashback_price = 2000;
        self iprintln("^2Cashback Cocktail Level 3!\n^3+10 percent bonus (Total: 45 percent cash back on all purchases)!");
    }
    else
    {
        self.can_buy_cashback = false;
        self iprintln("^2Cashback Cocktail Level 4 (MAX)!\n^3+5 percent bonus (Total: 50 percent cash back on all purchases)!");
    }
}

process_tombstone_purchase()
{
    self process_perk_purchase("specialty_fastreload", self.tombstone_price, self.original_speedcola_machine_location, "zombie_perk_bottle_sleight", self.has_tombstone);
    self.has_tombstone = true;
    self.can_buy_tombstone = false;
    self.last_speedcola_purchase_time = GetTime();
    if(self is_solo_lobby())
        self iprintln("^2Tombstone Soda Acquired!\n^3Solo: Self-revive while downed keeping all other perks!");
    else
        self iprintln("^2Tombstone Soda Acquired!\n^3Co-op: Drops a personal stash of weapons and perks if you bleed out!");
}

process_tactiquilla_purchase()
{
    price = (self.tactiquilla_level == 0) ? self.tactiquilla_price : self.tactiquilla_upgrade_price;
    self process_perk_purchase("specialty_fastreload", price, self.original_speedcola_machine_location, "zombie_perk_bottle_sleight");
    self.has_tactiquilla = true;
    self.tactiquilla_level++;
    self.last_speedcola_purchase_time = GetTime();
    if(self.tactiquilla_level == 1)
    {
        self thread tactiquilla_sprint_fire_think();
        self thread tactiquilla_ammo_refund_think();
        self iprintln("^2Tactiquilla Sangria Acquired!\n^3Fire & reload while sprinting! 20 percent ammo refund & Multi-kill bonus points!");
    }
    else
    {
        self.can_buy_tactiquilla = false;
        self iprintln("^2Tactiquilla Sangria Upgraded!\n^340 percent ammo refund & Multi-kill bonus points doubled (Max Level)!");
    }
}

restore_player_speed_scale()
{
    if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || is_true(self.fighters_fizz_active))
        return;

    expected_scale = 1.0;
    if(self hasPerk("specialty_longersprint") && isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
    {
        expected_scale = 1.0 + (0.10 * self.multi_staminup_counter);
    }
    self setmovespeedscale(expected_scale);
}

tactiquilla_restore_reload_sprint()
{
    self.tactiquilla_is_reloading = false;
    if(is_true(self.tactiquilla_sprint_blocked_for_reload))
    {
        self.tactiquilla_sprint_blocked_for_reload = false;
        if(!isDefined(self._allow_sprint) || self._allow_sprint == 1)
            self allowsprint(true);
    }
}

tactiquilla_reload_watcher()
{
    self endon("disconnect");
    self endon("death");
    self endon("tactiquilla_sprint_fire_singleton");
    self notify("tactiquilla_reload_watcher_singleton");
    self endon("tactiquilla_reload_watcher_singleton");

    while(is_true(self.has_tactiquilla))
    {
        self waittill("reload_start");
        if(!is_true(self.has_tactiquilla))
            break;

        self.tactiquilla_is_reloading = true;
        self.tactiquilla_reload_start_time = GetTime();
        self.tactiquilla_reload_weapon = self getcurrentweapon();
        self thread tactiquilla_reload_end_watcher();
    }
}

tactiquilla_reload_end_watcher()
{
    self endon("disconnect");
    self endon("death");
    self endon("tactiquilla_sprint_fire_singleton");
    self endon("tactiquilla_reload_watcher_singleton");
    self notify("tactiquilla_reload_end_singleton");
    self endon("tactiquilla_reload_end_singleton");

    evt = undefined;
    while(is_true(self.tactiquilla_is_reloading))
    {
        evt = self waittill_any_return("reload", "weapon_change", "weapon_change_complete", "grenade_fire", "weapon_fired", "player_downed");
        if(evt == "weapon_fired")
        {
            if(isDefined(self.tactiquilla_reload_start_time) && (GetTime() - self.tactiquilla_reload_start_time < 150))
                continue;

            cur_wep = self getcurrentweapon();
            if(isDefined(cur_wep) && weapondualwieldweaponname(cur_wep) != "none")
                continue;
        }
        break;
    }

    if(isDefined(evt) && evt == "reload")
        self.tactiquilla_last_fire_time = undefined;

    self tactiquilla_restore_reload_sprint();
}

tactiquilla_sprint_fire_think()
{
    self endon("disconnect");
    self endon("death");
    self notify("tactiquilla_sprint_fire_singleton");
    self endon("tactiquilla_sprint_fire_singleton");

    self setperk("specialty_sprintrecovery");
    self thread tactiquilla_reload_watcher();

    tactiquilla_boosted = false;
    tactiquilla_post_action_run = false;
    tactiquilla_post_action_start_time = 0;
    tactiquilla_post_action_held_sprint = false;

    while(is_true(self.has_tactiquilla))
    {
        if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || is_true(self.fighters_fizz_active) || is_true(self.tombstone_solo_active))
        {
            self tactiquilla_restore_reload_sprint();
            tactiquilla_post_action_run = false;
            tactiquilla_post_action_held_sprint = false;
            if(tactiquilla_boosted)
            {
                tactiquilla_boosted = false;
                self.tactiquilla_active_speed_scale = undefined;
                self restore_player_speed_scale();
            }
            wait 0.2;
            continue;
        }

        vel = self getvelocity();
        speed_2d = length((vel[0], vel[1], 0));
        cur_time = GetTime();

        if(is_true(self.tactiquilla_is_reloading))
        {
            reload_timed_out = (isDefined(self.tactiquilla_reload_start_time) && (cur_time - self.tactiquilla_reload_start_time > 8000));
            reload_weapon_changed = (isDefined(self.tactiquilla_reload_weapon) && self getcurrentweapon() != self.tactiquilla_reload_weapon);
            if(reload_timed_out || reload_weapon_changed || self isswitchingweapons() || self isthrowinggrenade() || self meleeButtonPressed())
            {
                self tactiquilla_restore_reload_sprint();
            }
            else if(!is_true(self.tactiquilla_sprint_blocked_for_reload) && !is_true(self.is_sliding))
            {
                // Block engine sprint-cancel so sprinting does not abort reload
                if(!isDefined(self._allow_sprint) || self._allow_sprint == 1)
                {
                    self allowsprint(false);
                    self.tactiquilla_sprint_blocked_for_reload = true;
                }
            }
        }
        else if(is_true(self.tactiquilla_sprint_blocked_for_reload))
        {
            self tactiquilla_restore_reload_sprint();
        }

        if(self isSprinting() || (self sprintbuttonpressed() && speed_2d > 40))
        {
            self.tactiquilla_last_sprint_time = cur_time;
        }
        else if(self adsbuttonpressed() || self getstance() != "stand" || speed_2d <= 40)
        {
            self.tactiquilla_last_sprint_time = undefined;
        }

        is_reloading = is_true(self.tactiquilla_is_reloading);

        if(self attackbuttonpressed() && !is_reloading)
        {
            self.tactiquilla_last_fire_time = cur_time;
        }

        recently_fired = (isDefined(self.tactiquilla_last_fire_time) && (cur_time - self.tactiquilla_last_fire_time < 150));
        is_firing = (self attackbuttonpressed() && !is_reloading) || recently_fired;
        in_action = is_firing || is_reloading;

        if(!in_action && tactiquilla_boosted && !tactiquilla_post_action_run)
        {
            if(!self isSprinting() && speed_2d > 40 && self getstance() == "stand" && !self adsbuttonpressed() && !self meleeButtonPressed() && !self isswitchingweapons() && !self isthrowinggrenade() && !is_true(self.is_sliding))
            {
                tactiquilla_post_action_run = true;
                tactiquilla_post_action_start_time = cur_time;
                tactiquilla_post_action_held_sprint = self sprintbuttonpressed();
            }
        }

        if(tactiquilla_post_action_run)
        {
            if(in_action)
            {
                tactiquilla_post_action_run = false;
                tactiquilla_post_action_held_sprint = false;
            }
            else
            {
                max_sprint_ms = 4000;
                if(self hasPerk("specialty_longersprint"))
                {
                    if(isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
                        max_sprint_ms = 9999999;
                    else
                        max_sprint_ms = 8000;
                }

                released_held_sprint = (tactiquilla_post_action_held_sprint && !self sprintbuttonpressed());
                if(self isSprinting() || speed_2d <= 40 || self getstance() != "stand" || self adsbuttonpressed() || self meleeButtonPressed() || self isswitchingweapons() || self isthrowinggrenade() || is_true(self.is_sliding) || released_held_sprint || (cur_time - tactiquilla_post_action_start_time >= max_sprint_ms))
                {
                    tactiquilla_post_action_run = false;
                    tactiquilla_post_action_held_sprint = false;
                }
            }
        }

        was_running = (isDefined(self.tactiquilla_last_sprint_time) && (cur_time - self.tactiquilla_last_sprint_time < 500));
        is_trying_to_run = (self sprintbuttonpressed() || was_running || self isSprinting() || tactiquilla_boosted);

        if((in_action && is_trying_to_run && speed_2d > 40 && self getstance() == "stand" && !self adsbuttonpressed() && !is_true(self.is_sliding)) || tactiquilla_post_action_run)
        {
            self.tactiquilla_last_sprint_time = cur_time;

            if(!tactiquilla_boosted)
            {
                tactiquilla_boosted = true;
                staminup_mult = 1.0;
                if(isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
                    staminup_mult = 1.0 + (0.10 * self.multi_staminup_counter);

                self.tactiquilla_active_speed_scale = 1.55 * staminup_mult;
                self setmovespeedscale(self.tactiquilla_active_speed_scale);
            }
        }
        else
        {
            if(tactiquilla_boosted)
            {
                tactiquilla_boosted = false;
                self.tactiquilla_active_speed_scale = undefined;
                self restore_player_speed_scale();
            }
        }

        wait 0.05;
    }

    self tactiquilla_restore_reload_sprint();
    if(tactiquilla_boosted)
    {
        self.tactiquilla_active_speed_scale = undefined;
        self restore_player_speed_scale();
    }
}

tactiquilla_ammo_refund_think()
{
    self endon("disconnect");
    self endon("death");
    self notify("tactiquilla_ammo_refund_singleton");
    self endon("tactiquilla_ammo_refund_singleton");

    while(is_true(self.has_tactiquilla))
    {
        self waittill("weapon_fired", weapon);

        self.tactiquilla_last_fire_time = GetTime();

        if(!is_true(self.has_tactiquilla))
            break;

        if(!isDefined(weapon) || weapon == "none")
            continue;

        if(maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(weapon))
            continue;

        if(issubstr(weapon, "grenade") || issubstr(weapon, "frag") || issubstr(weapon, "semtex") || issubstr(weapon, "claymore") || issubstr(weapon, "betty") || issubstr(weapon, "knife") || issubstr(weapon, "melee") || issubstr(weapon, "shield"))
            continue;

        clip_size = weaponclipsize(weapon);
        if(clip_size <= 0)
            continue;

        chance = (self.tactiquilla_level >= 2) ? 40 : 20;
        if(randomint(100) < chance)
        {
            cur_clip = self getweaponammoclip(weapon);
            if(cur_clip < clip_size)
            {
                self setweaponammoclip(weapon, cur_clip + 1);
            }
            else
            {
                cur_stock = self getweaponammostock(weapon);
                max_stock = weaponmaxammo(weapon);
                if(cur_stock < max_stock)
                {
                    self setweaponammostock(weapon, cur_stock + 1);
                }
            }
        }
    }
}

tactiquilla_on_zombie_kill()
{
    self endon("disconnect");
    self endon("death");

    cur_time = GetTime();
    if(!isDefined(self.tactiquilla_last_kill_time) || (cur_time - self.tactiquilla_last_kill_time > 1500))
    {
        self.tactiquilla_multikill_count = 1;
        self thread tactiquilla_multikill_timer();
    }
    else
    {
        self.tactiquilla_multikill_count++;
    }
    self.tactiquilla_last_kill_time = cur_time;
}

tactiquilla_multikill_timer()
{
    self endon("disconnect");
    self endon("death");
    self notify("tactiquilla_multikill_timer_singleton");
    self endon("tactiquilla_multikill_timer_singleton");

    while(true)
    {
        wait 0.1;
        if(!isDefined(self.tactiquilla_last_kill_time) || (GetTime() - self.tactiquilla_last_kill_time >= 1500))
            break;
    }

    count = self.tactiquilla_multikill_count;
    self.tactiquilla_multikill_count = 0;

    if(isDefined(count) && count >= 2)
    {
        points_per_kill = (self.tactiquilla_level >= 2) ? 20 : 10;
        bonus_points = count * points_per_kill;

        if(isDefined(self.multi_pointcrusher_counter) && self.multi_pointcrusher_counter > 0)
        {
            bonus_points *= (self.multi_pointcrusher_counter + 1);
        }

        self maps\mp\zombies\_zm_score::add_to_player_score(bonus_points);
        self playsoundtoplayer("zmb_cha_ching", self);
        self iprintln("^2Multi-Kill x" + count + "! ^3+" + bonus_points + " Bonus Points^7");
    }
}

process_repairman_purchase()
{
    price = self.repairman_price;
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", price, self.original_quickrevive_machine_location, bottle);
    self.has_repairman = true;
    self.repairman_level++;
    self.repairman_price = 2000 * (self.repairman_level + 1);
    self.last_quickrevive_purchase_time = GetTime();
    self iprintln("^2Repairman Rum Level " + self.repairman_level + "!\n^3Repairs window barriers super fast!\n^1Barrier repair points: x" + (10 * self.repairman_level) + "!");
}

process_ethereal_razor_purchase()
{
    price = self.ethereal_razor_price;
    self process_perk_purchase("specialty_armorvest", price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg");
    self.has_ethereal_razor = true;
    self.ethereal_razor_level++;
    self.ethereal_razor_price = 3000 * (self.ethereal_razor_level + 1);
    self.last_jugger_purchase_time = GetTime();
    self iprintln("^2Ethereal Razor Level " + self.ethereal_razor_level + "!\n^3Melee damage: x" + (6 * self.ethereal_razor_level) + "!\n^1Melee cleaves nearby zombies and heals you!");
}

process_dam_a_nade_purchase()
{
    price = self.dam_a_nade_price;
    self process_perk_purchase("specialty_armorvest", price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg");
    self.has_dam_a_nade = true;
    self.dam_a_nade_level++;
    self.dam_a_nade_price = 2500 * (self.dam_a_nade_level + 1);
    self.last_jugger_purchase_time = GetTime();
    
    lethal = self maps\mp\zombies\_zm_utility::get_player_lethal_grenade();
    if(isDefined(lethal) && lethal != "" && self hasweapon(lethal))
    {
        cur = self getweaponammoclip(lethal);
        self setweaponammoclip(lethal, cur + 1);
    }
    tactical = self maps\mp\zombies\_zm_utility::get_player_tactical_grenade();
    if(isDefined(tactical) && tactical != "" && self hasweapon(tactical))
    {
        cur = self getweaponammoclip(tactical);
        self setweaponammoclip(tactical, cur + 1);
    }

    self iprintln("^2Dam-A-Nade Level " + self.dam_a_nade_level + "!\n^3Grenade Damage: x" + (10 * self.dam_a_nade_level) + " | Explosive Damage: x" + (2 * self.dam_a_nade_level) + "\n^1Carrying +1 lethal & +1 tactical! Grenades regen at round end!");
}

process_fighters_fizz_purchase()
{
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", self.fighters_fizz_price, self.original_quickrevive_machine_location, bottle, self.has_fighters_fizz);
    self.has_fighters_fizz = true;
    self.can_buy_fighters_fizz = false;
    self.last_quickrevive_purchase_time = GetTime();
    self iprintln("^2Fighter's Fizz Acquired!\n^3Keep your weapons when downed!\n^1Kill a zombie while downed to self-revive and keep all perks!");
}

process_no_bear_brew_purchase()
{
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    if(!self.has_no_bear_brew)
    {
        self process_perk_purchase("specialty_quickrevive", self.no_bear_brew_price, self.original_quickrevive_machine_location, bottle, self.has_no_bear_brew);
        self.has_no_bear_brew = true;
        self.can_buy_no_bear_brew = false;
        self.can_buy_no_bear_brew_upgrade = true;
        self.last_quickrevive_purchase_time = GetTime();
        self iprintln("^2No Bear Brew Acquired!\n^3Prevents teddy bears from Mystery Box and bear bottles from Wunderfizz!");
    }
    else if(!self.has_no_bear_brew_upgrade)
    {
        self process_perk_purchase("specialty_quickrevive", self.no_bear_brew_upgrade_price, self.original_quickrevive_machine_location, bottle, self.has_no_bear_brew_upgrade);
        self.has_no_bear_brew_upgrade = true;
        self.can_buy_no_bear_brew_upgrade = false;
        self.can_move_box_this_round = true;
        self.last_quickrevive_purchase_time = GetTime();
        self iprintln("^2No Bear Brew Upgraded!\n^3Can move the Mystery Box or Der Wunderfizz to any inactive location once per round!");
    }
}

process_pack_a_box_purchase()
{
    if(self.pack_a_box_level >= 5)
        return;

    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", self.pack_a_box_price, self.original_quickrevive_machine_location, bottle, false);
    self.has_pack_a_box = true;
    self.pack_a_box_level++;
    self.last_quickrevive_purchase_time = GetTime();

    chance_pct = self.pack_a_box_level * 20;
    self.pack_a_box_price = 2500 * (self.pack_a_box_level + 1);

    if(self.pack_a_box_level >= 5)
    {
        self.can_buy_pack_a_box = false;
        self iprintln("^2Pack-A-Box Level " + self.pack_a_box_level + " [MAX]!\n^3Mystery Box weapons are 100 percent guaranteed to be Pack-A-Punched!");
    }
    else
    {
        self iprintln("^2Pack-A-Box Level " + self.pack_a_box_level + " Acquired!\n^3Chance to get a Pack-A-Punched weapon from Mystery Box: " + chance_pct + " percent!");
    }
}

process_timeslip_purchase()
{
    if(!self.has_timeslip)
    {
        self process_perk_purchase("specialty_armorvest", self.timeslip_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg", self.has_timeslip);
        self.has_timeslip = true;
        self.timeslip_level = 1;
        self.last_jugger_purchase_time = GetTime();
        self iprintln("^2Timeslip Acquired!\n^3Speeds up Mystery Box, Der Wunderfizz, and Pack-A-Punch speed!");
    }
    else if(self.timeslip_level == 1)
    {
        self process_perk_purchase("specialty_armorvest", self.timeslip_upgrade_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg", false);
        self.timeslip_level = 2;
        self.can_buy_timeslip = false;
        self.last_jugger_purchase_time = GetTime();
        self iprintln("^2Timeslip Upgraded!\n^3Instant Mystery Box, accelerated Der Wunderfizz, and lightning-fast Pack-A-Punch!");
    }
}

process_guardian_angel_purchase()
{
    if(!self.has_guardian_angel)
    {
        self process_perk_purchase("specialty_armorvest", self.guardian_angel_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg", self.has_guardian_angel);
        self.has_guardian_angel = true;
        self.guardian_angel_level = 1;
        self.guardian_angel_active = false;
        self.guardian_angel_charging = false;
        self.guardian_angel_kills = self.guardian_angel_kills_needed;
        self.last_jugger_purchase_time = GetTime();
        self iprintln("^2Guardian Angel Ale Acquired!\n^3Taking damage activates 5 seconds of invincibility!\n^1Kill 25 zombies to recharge!");
    }
    else if(self.guardian_angel_level == 1)
    {
        self process_perk_purchase("specialty_armorvest", self.guardian_angel_upgrade_price, self.original_jugger_machine_location, "zombie_perk_bottle_jugg", false);
        self.guardian_angel_level = 2;
        self.can_buy_guardian_angel = false;
        self.last_jugger_purchase_time = GetTime();
        self iprintln("^2Guardian Angel Ale Upgraded!\n^3Taking damage while charging grants 0.6s invincibility buffer!");
    }
}

guardian_angel_activate()
{
    self endon("disconnect");
    self endon("death");

    self.guardian_angel_active = true;
    self.guardian_angel_charging = true;
    self.guardian_angel_kills = 0;

    self iprintlnbold("^5[Guardian Angel Invincibility Active! (5s)]^7");
    self playsoundtoplayer("zmb_perks_jugga_upgrade", self);

    wait 5.0;

    self.guardian_angel_active = false;
    self iprintln("^3Guardian Angel Ale Expired! Kill 25 zombies to recharge!^7");
}

guardian_angel_buffer_activate()
{
    self endon("disconnect");
    self endon("death");

    self.guardian_angel_buffer_active = true;

    wait 0.6;

    self.guardian_angel_buffer_active = false;
}

process_staminup_jetpack_purchase()
{
    self process_perk_purchase("specialty_longersprint", self.jetpack_price, self.original_staminup_machine_location, level.staminup_bottle, self.has_jetpack);
    self.has_jetpack = true;
    self.last_staminup_purchase_time = GetTime();
    self iprintln("^2Exo Suit Acquired!\n^3Sprint + Change Stance to Exo Slide!\n^1Double Jump + Crouch to Ground Slam!\n^6Hold Aim [{+speed_throw}] in air to Hover!");
    self thread init_jetpack();
}

process_multi_staminup_purchase()
{
    self process_perk_purchase("specialty_longersprint", self.staminup_price, self.original_staminup_machine_location, level.staminup_bottle);
    self.multi_staminup_counter++;
    self.staminup_price = self.starting_staminup_price * (self.multi_staminup_counter + 1);
    self.last_staminup_purchase_time = GetTime();

    scale = 1.0 + (0.10 * self.multi_staminup_counter);
    self setmovespeedscale(scale);

    self setperk("specialty_unlimitedsprint");
    self setclientdvar("player_sprintUnlimited", "1");
    setdvar("player_sprintUnlimited", 1);
    self setclientdvar("player_sprintTime", "999.0");
    setdvar("player_sprintTime", 999.0);

    self iprintln("^3Multi-Stamin-Up Level " + self.multi_staminup_counter + "\n^2Speed: +" + (self.multi_staminup_counter * 10) + " percent | ^1You now have unlimited sprint!");
}

process_bandolier_bandit_purchase()
{
    self process_perk_purchase("specialty_longersprint", self.bandolier_bandit_price, self.original_staminup_machine_location, level.staminup_bottle);
    self.has_bandolier_bandit = true;
    self.bandolier_bandit_level++;
    self.bandolier_bandit_price = 3000 * (self.bandolier_bandit_level + 1);
    self.last_staminup_purchase_time = GetTime();

    if(!isDefined(self.bandolier_stash))
        self.bandolier_stash = [];
    if(!isDefined(self.bandolier_prev_stock))
        self.bandolier_prev_stock = [];

    weapons = self getweaponslist(1);
    if(isDefined(weapons))
    {
        foreach(w in weapons)
        {
            if(self bandolier_skip_weapon(w))
                continue;

            cur_stock = self getweaponammostock(w);
            nat_max = weaponmaxammo(w);
            if(isDefined(nat_max) && nat_max > 0 && !is_true(level.bandolier_true_max_probed[w]))
            {
                self bandolier_probe_true_max(w, cur_stock, nat_max);
                cur_stock = self getweaponammostock(w);
            }

            stash_max = self bandolier_get_stash_max(w);
            self.bandolier_stash[w] = stash_max;
            self.bandolier_prev_stock[w] = cur_stock;
        }
    }

    self iprintln("^3Bandolier Bandit Level " + self.bandolier_bandit_level + "!\n^2Max reserve ammo increased by +20 percent\n^3Total Reserve Ammo: +" + (self.bandolier_bandit_level * 20) + " percent!");
    self thread bandolier_bandit_think();
}

process_blood_bullets_purchase()
{
    self process_perk_purchase("specialty_longersprint", self.blood_bullets_price, self.original_staminup_machine_location, level.staminup_bottle, self.has_blood_bullets);
    self.has_blood_bullets = true;
    self.can_buy_blood_bullets = false;
    self.last_staminup_purchase_time = GetTime();

    self iprintln("^2Blood Bullets Acquired!\n^3Ammo in active gun slowly regenerates into clip.\n^1Clip size determines frequency!");
    self thread blood_bullets_think();
}

process_nitrogen_cooled_purchase()
{
    self process_perk_purchase("specialty_longersprint", self.nitrogen_cooled_price, self.original_staminup_machine_location, level.staminup_bottle, self.has_nitrogen_cooled);
    self.has_nitrogen_cooled = true;
    self.can_buy_nitrogen_cooled = false;
    self.last_staminup_purchase_time = GetTime();

    self iprintln("^2Nitrogen Cooled Acquired!\n^3Nearby zombies will slow to a walking pace!");
    self thread nitrogen_cooled_think();
}

bandolier_probe_true_max(w, cur_stock, native_max)
{
    if(!isDefined(level.bandolier_true_max_probed))
        level.bandolier_true_max_probed = [];
    if(!isDefined(level.bandolier_overcap_ok))
        level.bandolier_overcap_ok = [];
    if(!isDefined(level.weapon_true_max_stock))
        level.weapon_true_max_stock = [];

    if(is_true(level.bandolier_true_max_probed[w]))
        return;

    if(!isDefined(native_max) || native_max <= 0)
        return;

    level.bandolier_true_max_probed[w] = true;

    dw = weapondualwieldweaponname(w);
    has_dw = (isDefined(dw) && dw != "none" && dw != "" && dw != w);
    c_clip = self getweaponammoclip(w);
    lh_clip = has_dw ? self getweaponammoclip(dw) : 0;

    if(cur_stock <= native_max)
    {
        self GiveMaxAmmo(w);
        probed_max = self GetWeaponAmmoStock(w);
        if(probed_max > native_max)
        {
            if(!isDefined(level.weapon_true_max_stock[w]) || probed_max > level.weapon_true_max_stock[w])
                level.weapon_true_max_stock[w] = probed_max;
            self SetWeaponAmmoStock(w, probed_max);
            if(self GetWeaponAmmoStock(w) >= probed_max)
                level.bandolier_overcap_ok[w] = true;
            else
                level.bandolier_overcap_ok[w] = false;
        }
        if(self GetWeaponAmmoStock(w) != cur_stock)
            self SetWeaponAmmoStock(w, cur_stock);
    }
    else
    {
        self SetWeaponAmmoStock(w, cur_stock);
        after_set = self GetWeaponAmmoStock(w);

        if(after_set >= cur_stock)
        {
            level.bandolier_overcap_ok[w] = true;
            self GiveMaxAmmo(w);
            probed_max = self GetWeaponAmmoStock(w);
            if(probed_max > cur_stock && (!isDefined(level.weapon_true_max_stock[w]) || probed_max > level.weapon_true_max_stock[w]))
                level.weapon_true_max_stock[w] = probed_max;
            if(self GetWeaponAmmoStock(w) != cur_stock)
                self SetWeaponAmmoStock(w, cur_stock);
        }
        else
        {
            level.bandolier_overcap_ok[w] = false;
            self GiveMaxAmmo(w);
            if(self GetWeaponAmmoStock(w) < cur_stock)
                self GiveStartAmmo(w);
            probed_max = self GetWeaponAmmoStock(w);
            if(probed_max > cur_stock && (!isDefined(level.weapon_true_max_stock[w]) || probed_max > level.weapon_true_max_stock[w]))
                level.weapon_true_max_stock[w] = probed_max;
        }
    }

    if(isDefined(c_clip))
        self setweaponammoclip(w, c_clip);
    if(has_dw && isDefined(lh_clip))
        self setweaponammoclip(dw, lh_clip);
}

bandolier_try_add_stock(w, amount, effective_max, native_max)
{
    if(!isDefined(level.bandolier_overcap_ok))
        level.bandolier_overcap_ok = [];

    stock_before = self GetWeaponAmmoStock(w);
    missing = effective_max - stock_before;
    if(missing <= 0 || amount <= 0)
        return 0;

    if(stock_before < native_max || is_true(level.bandolier_overcap_ok[w]))
    {
        target = stock_before + amount;
        if(target > effective_max)
            target = effective_max;

        self SetWeaponAmmoStock(w, target);
        stock_after = self GetWeaponAmmoStock(w);
        added = stock_after - stock_before;

        if(stock_before >= native_max && stock_after < stock_before)
        {
            level.bandolier_overcap_ok[w] = false;
            dw = weapondualwieldweaponname(w);
            has_dw = (isDefined(dw) && dw != "none" && dw != "" && dw != w);
            c_clip = self getweaponammoclip(w);
            lh_clip = has_dw ? self getweaponammoclip(dw) : 0;

            self GiveMaxAmmo(w);
            if(self GetWeaponAmmoStock(w) < stock_before)
                self GiveStartAmmo(w);
            if(isDefined(c_clip))
                self setweaponammoclip(w, c_clip);
            if(has_dw && isDefined(lh_clip))
                self setweaponammoclip(dw, lh_clip);

            stock_after = self GetWeaponAmmoStock(w);
            added = stock_after - stock_before;
            if(added > amount)
                added = amount;
        }
        if(added < 0)
            added = 0;
        return added;
    }

    dw = weapondualwieldweaponname(w);
    has_dw = (isDefined(dw) && dw != "none" && dw != "" && dw != w);
    max_overshoot = weaponclipsize(w);
    if(!isDefined(max_overshoot) || max_overshoot < 1)
        max_overshoot = 1;
    if(has_dw)
    {
        lh_clip_sz = weaponclipsize(dw);
        if(isDefined(lh_clip_sz) && lh_clip_sz > 0)
            max_overshoot += lh_clip_sz;
    }

    if(missing <= (amount + max_overshoot))
    {
        c_clip = self getweaponammoclip(w);
        lh_clip = has_dw ? self getweaponammoclip(dw) : 0;

        if(!isDefined(level.bandolier_overcap_ok[w]))
        {
            target = stock_before + amount;
            if(target > effective_max)
                target = effective_max;

            self SetWeaponAmmoStock(w, target);
            stock_after = self GetWeaponAmmoStock(w);
            if(stock_after > stock_before)
            {
                level.bandolier_overcap_ok[w] = true;
                return stock_after - stock_before;
            }
            level.bandolier_overcap_ok[w] = false;
        }

        self GiveMaxAmmo(w);
        if(self GetWeaponAmmoStock(w) < stock_before)
            self GiveStartAmmo(w);
        if(isDefined(c_clip))
            self setweaponammoclip(w, c_clip);
        if(has_dw && isDefined(lh_clip))
            self setweaponammoclip(dw, lh_clip);

        stock_after = self GetWeaponAmmoStock(w);
        if(stock_after > effective_max)
        {
            if(!isDefined(level.weapon_true_max_stock))
                level.weapon_true_max_stock = [];
            level.weapon_true_max_stock[w] = stock_after;
        }
        else if(stock_after <= native_max && effective_max > native_max)
        {
            if(isDefined(level.weapon_true_max_stock))
                level.weapon_true_max_stock[w] = native_max;
        }
        added = stock_after - stock_before;
        if(added < 0)
            added = 0;
        if(added > amount)
        {
            if(!isDefined(self.bandolier_debt))
                self.bandolier_debt = [];
            if(!isDefined(self.bandolier_debt[w]))
                self.bandolier_debt[w] = 0;
            self.bandolier_debt[w] += (added - amount);
            added = amount;
        }
        return added;
    }

    return 0;
}

bandolier_bandit_think()
{
    self endon("disconnect");
    self endon("death");
    self notify("bandolier_bandit_think_singleton");
    self endon("bandolier_bandit_think_singleton");

    self thread bandolier_bandit_max_ammo_watcher();
    self thread bandolier_ammo_regen_watcher();

    if(!isDefined(self.bandolier_stash))
        self.bandolier_stash = [];
    if(!isDefined(self.bandolier_prev_stock))
        self.bandolier_prev_stock = [];

    self bandolier_hud_create();

    if(!isDefined(self.bandolier_prev_stash_max))
        self.bandolier_prev_stash_max = [];

    while(is_true(self.has_bandolier_bandit))
    {
        wait 0.1;
        if(!is_true(self.has_bandolier_bandit))
            break;

        if(isDefined(self.bandolier_bandit_level) && self.bandolier_bandit_level > 0 && isAlive(self) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            weapons = self getweaponslist(1);
            cur_active_weap = self getCurrentWeapon();

            cached_keys = getarraykeys(self.bandolier_prev_stock);
            if(isDefined(cached_keys))
            {
                foreach(saved_w in cached_keys)
                {
                    if(!self hasWeapon(saved_w))
                    {
                        self.bandolier_prev_stock[saved_w] = undefined;
                        self.bandolier_stash[saved_w] = undefined;
                        self.bandolier_prev_stash_max[saved_w] = undefined;
                        if(isDefined(self.bandolier_debt))
                            self.bandolier_debt[saved_w] = undefined;
                    }
                }
            }

            if(isDefined(weapons))
            {
                foreach(w in weapons)
                {
                    if(self bandolier_skip_weapon(w))
                        continue;

                    cur_stock = self getweaponammostock(w);
                    native_max = weaponmaxammo(w);
                    if(isDefined(native_max) && native_max > 0 && !is_true(level.bandolier_true_max_probed[w]))
                    {
                        self bandolier_probe_true_max(w, cur_stock, native_max);
                        cur_stock = self getweaponammostock(w);
                    }

                    stash_max = self bandolier_get_stash_max(w);
                    if(stash_max <= 0)
                        continue;

                    if(!isDefined(self.bandolier_stash[w]))
                        self.bandolier_stash[w] = stash_max;
                    else if(isDefined(self.bandolier_prev_stash_max[w]) && stash_max > self.bandolier_prev_stash_max[w])
                    {
                        delta_stash = stash_max - self.bandolier_prev_stash_max[w];
                        if(isDefined(self.bandolier_debt) && isDefined(self.bandolier_debt[w]) && self.bandolier_debt[w] > 0)
                        {
                            if(delta_stash >= self.bandolier_debt[w])
                            {
                                delta_stash -= self.bandolier_debt[w];
                                self.bandolier_debt[w] = 0;
                            }
                            else
                            {
                                self.bandolier_debt[w] -= delta_stash;
                                delta_stash = 0;
                            }
                        }
                        self.bandolier_stash[w] += delta_stash;
                        if(self.bandolier_stash[w] > stash_max)
                            self.bandolier_stash[w] = stash_max;
                    }
                    self.bandolier_prev_stash_max[w] = stash_max;

                    prev_stock = self.bandolier_prev_stock[w];
                    effective_max = self bandolier_get_vanilla_stock(w);
                    if(!isDefined(native_max) || native_max <= 0)
                        native_max = effective_max;

                    if(!isDefined(prev_stock))
                    {
                        self.bandolier_stash[w] = stash_max;
                        self.bandolier_prev_stock[w] = cur_stock;
                    }
                    else if((cur_stock - prev_stock) >= 2 && (cur_stock >= effective_max || (native_max > 0 && cur_stock >= native_max && effective_max <= native_max) || (native_max <= 0 && self GetFractionMaxAmmo(w) >= 0.999)))
                    {
                        refill_stash = stash_max;
                        if(isDefined(self.bandolier_debt) && isDefined(self.bandolier_debt[w]) && self.bandolier_debt[w] > 0)
                        {
                            if(refill_stash >= self.bandolier_debt[w])
                            {
                                refill_stash -= self.bandolier_debt[w];
                                self.bandolier_debt[w] = 0;
                            }
                            else
                            {
                                self.bandolier_debt[w] -= refill_stash;
                                refill_stash = 0;
                            }
                        }
                        self.bandolier_stash[w] = refill_stash;
                    }

                    if(effective_max > 0)
                        can_refill_stock = (cur_stock < effective_max);
                    else
                        can_refill_stock = (self GetFractionMaxAmmo(w) < 1.0);
                    if(self.bandolier_stash[w] > 0 && can_refill_stock)
                    {
                        added = self bandolier_try_add_stock(w, self.bandolier_stash[w], effective_max, native_max);
                        if(added > 0)
                        {
                            self.bandolier_stash[w] -= added;
                            if(self.bandolier_stash[w] < 0)
                                self.bandolier_stash[w] = 0;
                            cur_stock = self GetWeaponAmmoStock(w);
                        }
                    }

                    self.bandolier_prev_stock[w] = cur_stock;
                }
            }

            self bandolier_hud_update(cur_active_weap);
        }
        else
        {
            if(isDefined(self.bandolier_hud))
                self.bandolier_hud.alpha = 0;
        }
    }

    if(isDefined(self.bandolier_hud))
    {
        self.bandolier_hud destroy();
        self.bandolier_hud = undefined;
    }
}

bandolier_bandit_max_ammo_watcher()
{
    self endon("disconnect");
    self endon("death");
    self notify("bandolier_bandit_watcher_singleton");
    self endon("bandolier_bandit_watcher_singleton");

    while(is_true(self.has_bandolier_bandit))
    {
        self waittill("zmb_max_ammo");
        wait 0.05;
        if(is_true(self.has_bandolier_bandit) && isDefined(self.bandolier_bandit_level) && self.bandolier_bandit_level > 0)
        {
            weapons = self getweaponslist(1);
            if(isDefined(weapons))
            {
                foreach(w in weapons)
                {
                    if(self bandolier_skip_weapon(w))
                        continue;

                    stock_refilled = self getweaponammostock(w);
                    if(stock_refilled > 0)
                    {
                        if(!isDefined(level.weapon_true_max_stock[w]) || stock_refilled > level.weapon_true_max_stock[w])
                            level.weapon_true_max_stock[w] = stock_refilled;
                    }

                    stash_max = self bandolier_get_stash_max(w);
                    if(isDefined(self.bandolier_debt) && isDefined(self.bandolier_debt[w]) && self.bandolier_debt[w] > 0)
                    {
                        if(stash_max >= self.bandolier_debt[w])
                        {
                            stash_max -= self.bandolier_debt[w];
                            self.bandolier_debt[w] = 0;
                        }
                        else
                        {
                            self.bandolier_debt[w] -= stash_max;
                            stash_max = 0;
                        }
                    }
                    self.bandolier_stash[w] = stash_max;

                    self.bandolier_prev_stock[w] = stock_refilled;
                }
            }
            cur_active_weap = self getCurrentWeapon();
            self bandolier_hud_update(cur_active_weap);
        }
    }
}

bandolier_has_ammo_regen()
{
    if(!isDefined(self.perkarray))
        return false;

    for(i = 0; i < self.perkarray.size; i++)
    {
        if(isDefined(self.perkarray[i]) && isDefined(self.perkarray[i].name) && self.perkarray[i].name == "Ammo_Regen")
            return true;
    }
    return false;
}

bandolier_regen_stash_tick(w, stash_max)
{
    if(!isDefined(self.bandolier_stash))
        self.bandolier_stash = [];
    if(!isDefined(self.bandolier_stash[w]))
        self.bandolier_stash[w] = 0;

    if(isDefined(self.bandolier_debt) && isDefined(self.bandolier_debt[w]) && self.bandolier_debt[w] > 0)
    {
        self.bandolier_debt[w] -= 1;
        if(self.bandolier_debt[w] < 0)
            self.bandolier_debt[w] = 0;
    }
    else if(self.bandolier_stash[w] < stash_max)
    {
        self.bandolier_stash[w] += 1;
        if(self.bandolier_stash[w] > stash_max)
            self.bandolier_stash[w] = stash_max;
        self bandolier_hud_update(self getCurrentWeapon());
    }
}

bandolier_ammo_regen_watcher()
{
    self endon("disconnect");
    self endon("death");
    self notify("bandolier_ammo_regen_watcher_singleton");
    self endon("bandolier_ammo_regen_watcher_singleton");

    stuck_armed = [];

    while(is_true(self.has_bandolier_bandit))
    {
        if(!self bandolier_has_ammo_regen())
        {
            wait 0.5;
            continue;
        }

        if(isDefined(self.bandolier_bandit_level) && self.bandolier_bandit_level > 0 && isAlive(self) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.afterlife) && !isDefined(self.e_whos_who_corpse))
        {
            weapons = self getweaponslist(1);
            if(isDefined(weapons))
            {
                foreach(w in weapons)
                {
                    if(!is_true(self.has_bandolier_bandit) || !self bandolier_has_ammo_regen())
                        break;

                    if(self bandolier_skip_weapon(w))
                    {
                        wait 0.1;
                        continue;
                    }

                    cur_stock = self getweaponammostock(w);
                    native_max = weaponmaxammo(w);
                    if(isDefined(native_max) && native_max > 0 && !is_true(level.bandolier_true_max_probed[w]))
                    {
                        self bandolier_probe_true_max(w, cur_stock, native_max);
                        cur_stock = self getweaponammostock(w);
                    }

                    effective_max = self bandolier_get_vanilla_stock(w);
                    if(!isDefined(native_max) || native_max <= 0)
                        native_max = effective_max;

                    stash_max = self bandolier_get_stash_max(w);
                    if(stash_max <= 0)
                    {
                        wait 0.1;
                        continue;
                    }

                    // If external Ammo_Regen stalls at native_max (GetFractionMaxAmmo == 1) on an overcap weapon,
                    // wait one full regen cycle before nudging +1 to native_max + 1 so external regen resumes naturally
                    if(effective_max > native_max && is_true(level.bandolier_overcap_ok[w]) && cur_stock >= native_max && cur_stock < effective_max && self GetFractionMaxAmmo(w) == 1)
                    {
                        if(is_true(stuck_armed[w]))
                        {
                            self SetWeaponAmmoStock(w, cur_stock + 1);
                            if(isDefined(self.bandolier_prev_stock))
                                self.bandolier_prev_stock[w] = self GetWeaponAmmoStock(w);
                            stuck_armed[w] = false;
                        }
                        else
                        {
                            stuck_armed[w] = true;
                        }
                    }
                    else
                    {
                        stuck_armed[w] = false;
                        if((effective_max > 0 && cur_stock >= effective_max) || (effective_max <= 0 && self GetFractionMaxAmmo(w) >= 1.0))
                        {
                            self bandolier_regen_stash_tick(w, stash_max);
                        }
                    }

                    wait 0.1;
                }
            }
        }
        wait 1.0;
    }
}

blood_bullets_think()
{
    self endon("disconnect");
    self endon("death");
    self notify("blood_bullets_think_singleton");
    self endon("blood_bullets_think_singleton");

    while(is_true(self.has_blood_bullets))
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.is_purchasing) && !is_true(self.afterlife) && !isDefined(self.e_whos_who_corpse))
        {
            w = self getcurrentweapon();
            if(isDefined(w) && w != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(w))
            {
                clip_size = weaponclipsize(w);
                if(clip_size > 0)
                {
                    cur_clip = self getweaponammoclip(w);
                    if(cur_clip < clip_size)
                    {
                        delay = clamp(25.0 / clip_size, 0.4, 2.0);
                        wait delay;
                        if(self getcurrentweapon() == w && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
                        {
                            now_clip = self getweaponammoclip(w);
                            if(now_clip < clip_size)
                            {
                                self setweaponammoclip(w, now_clip + 1);
                            }
                        }
                        continue;
                    }
                }
            }
        }
        wait 0.5;
    }
}

nitrogen_cooled_think()
{
    self endon("disconnect");
    self endon("death");
    self notify("nitrogen_cooled_think_singleton");
    self endon("nitrogen_cooled_think_singleton");

    while(is_true(self.has_nitrogen_cooled))
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.afterlife))
        {
            zombies = get_round_enemy_array();
            cur_time = getTime();

            foreach(z in zombies)
            {
                if(isDefined(z) && isAlive(z) && !is_true(z.is_frozen))
                {
                    dist = distance(z.origin, self.origin);
                    if(dist <= 200)
                    {
                        if(!is_true(z.nitrogen_slowed))
                        {
                            z.nitrogen_slowed = true;
                            z.nitrogen_orig_speed = isDefined(z.zombie_move_speed) ? z.zombie_move_speed : "run";
                            if(z.nitrogen_orig_speed != "walk")
                            {
                                z set_zombie_run_cycle("walk");
                                z.zombie_move_speed = "walk";
                            }
                        }
                        z.nitrogen_last_contact = cur_time;
                    }
                    else if(is_true(z.nitrogen_slowed) && isDefined(z.nitrogen_last_contact))
                    {
                        if(cur_time - z.nitrogen_last_contact >= 600)
                        {
                            if(isDefined(z.nitrogen_orig_speed))
                            {
                                z set_zombie_run_cycle(z.nitrogen_orig_speed);
                                z.zombie_move_speed = z.nitrogen_orig_speed;
                                z.nitrogen_orig_speed = undefined;
                            }
                            z.nitrogen_slowed = undefined;
                            z.nitrogen_last_contact = undefined;
                        }
                    }
                }
            }
        }
        wait 0.25;
    }
}

process_muscle_milk_purchase()
{
    level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", self.muscle_milk_price, self.original_quickrevive_machine_location, bottle, self.has_muscle_milk);
    self.has_muscle_milk = true;
    self.had_quickrevive = true;
    self.muscle_milk_cooldown = false;
    self.last_quickrevive_purchase_time = GetTime();
    self notify("muscle_milk_restart");
    self iprintln("^2Muscle Milk Acquired!\n^3Now you can electrocute when you use your melee weapon.\n^1Cooldown: 15 seconds");
    self thread monitor_muscle_milk();
}

process_whos_who_purchase()
{
    bottle = isDefined(level.quickrevive_bottle) ? level.quickrevive_bottle : "zombie_perk_bottle_revive";
    self process_perk_purchase("specialty_quickrevive", self.whos_who_price, self.original_quickrevive_machine_location, bottle, self.has_whos_who);
    // give_perk on specialty_finalstand sets lives = 1, which arms the chugabud clone last-stand
    self maps\mp\zombies\_zm_perks::give_perk("specialty_finalstand");
    self.has_whos_who = true;
    self.whos_who_active = false;
    self.last_quickrevive_purchase_time = GetTime();
    self notify("perk_acquired");
    self iprintln("^2Who's Who Acquired!\n^3When you fall, a clone of you will remain at your body.\n^1Revive yourself before it bleeds out!");
}

// custom Who's Who last stand: unlike the stock chugabud one it never notifies
// "fake_death" (that notify is what makes perk_think strip every perk) and never
// takes the weapons away, so the player keeps everything in shadow mode and
// after being revived; only Who's Who itself is removed once spent
whos_who_laststand()
{
    self endon("player_suicide");
    self endon("disconnect");

    self.whos_who_active = true;
    cur_ext = self capture_external_custom_perks();
    if(cur_ext.size == 0 && isDefined(self.saved_ext_custom_perks) && self.saved_ext_custom_perks.size > 0)
        cur_ext = self.saved_ext_custom_perks;
    self.whos_who_saved_ext_custom_perks = cur_ext;
    self maps\mp\zombies\_zm_laststand::increment_downed_stat();
    self.whos_who_finishing = false;
    self.health = self.maxhealth;

    self allowstand(false);
    self allowcrouch(false);
    self allowprone(true);
    self.ignoreme = true;
    self enableinvulnerability();
    self freezecontrols(true);
    wait 0.9;

    if(self is_player_out_of_bounds(undefined))
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
    }

    playsoundatposition("evt_ww_disappear", self.origin);
    playfx(level._effect["chugabud_revive_fx"], self.origin);

    corpse = maps\mp\zombies\_zm_clone::spawn_player_clone(self, self.origin, undefined, self.whos_who_shader);
    corpse.angles = self.angles;
    corpse maps\mp\zombies\_zm_clone::clone_give_weapon("m1911_zm");
    corpse maps\mp\zombies\_zm_clone::clone_animate("laststand");
    corpse.revive_hud = self whos_who_revive_hud_create();
    corpse thread maps\mp\zombies\_zm_laststand::revive_trigger_spawn();
    corpse thread whos_who_corpse_revive_icon(self);
    corpse thread whos_who_corpse_cleanup_on_spectator(self);
    self.e_whos_who_corpse = corpse;

    // the perk is spent as soon as the clone exists: removing it here stops the
    // engine's chugabud check (lives > 0 + specialty_finalstand) from spawning a
    // fresh clone on every fall while the player is in shadow mode
    self whos_who_remove_perk();

    spawnpoint = self get_safe_whos_who_shadow_spawnpoint();
    self setorigin(spawnpoint.origin);
    self setplayerangles(spawnpoint.angles);
    playsoundatposition("evt_ww_appear", spawnpoint.origin);
    playfx(level._effect["chugabud_revive_fx"], spawnpoint.origin);
    self allowstand(true);
    self allowcrouch(true);
    self allowprone(true);
    self.ignoreme = false;
    self setstance("stand");
    self freezecontrols(false);
    wait 1;
    self disableinvulnerability();
    if(isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
        self thread restore_external_custom_perks(self.whos_who_saved_ext_custom_perks);

    // solo: re-arm quick revive so falling again in shadow mode self-revives cleanly
    saved_lives = self.lives;
    self.whos_who_saved_lives = saved_lives;
    if(getdvar("mapname") == "zm_prison" && !isDefined(self.motd_saved_afterlife_lives))
        self.motd_saved_afterlife_lives = (isDefined(self.lives) && self.lives > 0) ? self.lives : 1;
    if(self is_solo_lobby() && self hasPerk("specialty_quickrevive") && getdvar("mapname") != "zm_prison")
        self.lives = 1;

    ww_time = 45.0;
    self thread whos_who_downed_hud(ww_time);
    self thread whos_who_cleanup_on_shadow_down(corpse, saved_lives);
    corpse thread whos_who_bleed_timer(ww_time);
    corpse waittill_any("player_revived", "bleedout_time_over");

    if(!is_true(self.whos_who_active) || self.whos_who_finishing)
        return;

    self notify("whos_who_ended");

    if(isDefined(corpse.bled_out) && corpse.bled_out)
        self whos_who_finish(corpse, false, saved_lives);
    else
        self whos_who_finish(corpse, true, saved_lives);
}

whos_who_finish(corpse, was_revived, saved_lives)
{
    if(self.whos_who_finishing)
        return;
    self.whos_who_finishing = true;
    self.whos_who_active = false;

    self notify("whos_who_ended");

    if(was_revived)
    {
        self setorigin(corpse.origin);
        self setplayerangles(corpse.angles);
        playsoundatposition("evt_ww_appear", corpse.origin);
        playfx(level._effect["chugabud_revive_fx"], corpse.origin);
        if(isDefined(saved_lives))
            self.lives = saved_lives;
        if(isDefined(self.motd_saved_afterlife_lives))
        {
            self.lives = self.motd_saved_afterlife_lives;
            self.motd_saved_afterlife_lives = undefined;
        }

        self whos_who_corpse_cleanup(corpse, true);
        self whos_who_remove_perk();
        self.whos_who_active = false;
        self.whos_who_finishing = false;
        self.e_whos_who_corpse = undefined;
        self allowstand(true);
        self allowcrouch(true);
        self allowprone(true);
        self setstance("stand");
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);
        self.is_purchasing = false;
        self.machine_is_in_use = false;

        if(isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
        {
            self thread restore_external_custom_perks(self.whos_who_saved_ext_custom_perks);
            self.whos_who_saved_ext_custom_perks = undefined;
        }

        if(is_true(self.has_muscle_milk))
        {
            if(getdvar("mapname") == "zm_prison" && !self hasPerk("specialty_quickrevive"))
            {
                level.solo_game_free_player_quickrevive = 1;
                self maps\mp\zombies\_zm_perks::give_perk("specialty_quickrevive");
            }
            self.had_quickrevive = true;
            self.has_muscle_milk = true;
            self.muscle_milk_cooldown = false;
            self notify("muscle_milk_restart");
            self thread monitor_muscle_milk();
        }
    }
    else
    {
        corpse_origin = corpse.origin;
        corpse_angles = corpse.angles;
        if(!maps\mp\zombies\_zm_utility::check_point_in_enabled_zone(corpse_origin, 1, getentarray("player_volume", "script_noteworthy")))
        {
            safe = self get_safe_respawn_point();
            corpse_origin = safe.origin;
            corpse_angles = safe.angles;
        }

        self whos_who_corpse_cleanup(corpse, false);
        self whos_who_remove_perk();
        self.has_whos_who = false;
        self.whos_who_active = false;
        self.can_buy_whos_who = true;
        self.fighters_fizz_saved_has_whos_who = false;
        self.e_whos_who_corpse = undefined;

        self setorigin(corpse_origin);
        self setplayerangles(corpse_angles);

        if(is_true(self.has_fighters_fizz))
        {
            self.whos_who_finishing = true;
            cur_primaries = self getweaponslistprimaries();
            if(isDefined(cur_primaries) && cur_primaries.size > 0)
                self.fighters_fizz_saved_weapons = cur_primaries;
            cur_w = self getcurrentweapon();
            if(isDefined(cur_w) && cur_w != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(cur_w))
                self.fighters_fizz_saved_active_weapon = cur_w;

            self.fighters_fizz_active = true;
            self fighters_fizz_prepare_lives(saved_lives);
            if(!isDefined(self.fighters_fizz_coop_snapshot))
                self.fighters_fizz_coop_snapshot = self capture_tombstone_snapshot(true);

            self allowstand(false);
            self allowcrouch(false);
            self allowprone(true);
            self setstance("prone");
            self setmovespeedscale(0.35);

            self thread maps\mp\zombies\_zm_laststand::playerlaststand(undefined, undefined, 1000, "MOD_SUICIDE", "none", (1,0,0), "none", 0, 0);
            self thread fighters_fizz_active_laststand();
        }
        else if(self is_solo_lobby() && is_true(self.has_tombstone))
        {
            self thread tombstone_solo_finish_after_shadow_down(saved_lives, corpse_origin);
        }
        else if(self is_solo_lobby() && ((getdvar("mapname") != "zm_prison" && (self hasPerk("specialty_quickrevive") || (isDefined(saved_lives) && saved_lives > 0))) || (getdvar("mapname") == "zm_prison" && self hasPerk("specialty_quickrevive"))))
        {
            self.whos_who_finishing = false;
            self.had_quickrevive = false;
            if(self hasPerk("specialty_quickrevive"))
            {
                self unsetperk("specialty_quickrevive");
                self.num_perks--;
                self maps\mp\zombies\_zm_perks::set_perk_clientfield("specialty_quickrevive", 0);
            }
            if(getdvar("mapname") == "zm_prison")
            {
                if(isDefined(self.motd_saved_afterlife_lives))
                {
                    self.lives = self.motd_saved_afterlife_lives;
                    self.motd_saved_afterlife_lives = undefined;
                }
                else if(isDefined(saved_lives))
                {
                    self.lives = saved_lives;
                }
                self setclientfieldtoplayer("player_lives", self.lives);
            }
            else
            {
                self.lives = max(0, (isDefined(saved_lives) ? saved_lives : 1) - 1);
            }
            playsoundatposition("evt_ww_appear", corpse_origin);
            playfx(level._effect["chugabud_revive_fx"], corpse_origin);
            self iprintlnbold("^3Who's Who expired! Solo Quick Revive activated!");
            self playsound("zmb_perks_packa_ready");
            self.health = self.maxhealth;
            self allowstand(true);
            self allowcrouch(true);
            self allowprone(true);
            self setstance("stand");
            if(!isDefined(self.tactiquilla_active_speed_scale))
            {
                expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
                self setmovespeedscale(expected_scale);
            }
            if(isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
            {
                self thread restore_external_custom_perks(self.whos_who_saved_ext_custom_perks);
                self.whos_who_saved_ext_custom_perks = undefined;
            }
        }
        else
        {
            self.whos_who_finishing = false;
            self.whos_who_saved_ext_custom_perks = undefined;
            if(getdvar("mapname") == "zm_prison")
            {
                prison_lives = isDefined(saved_lives) ? saved_lives : (isDefined(self.lives) ? self.lives : 0);
                if(prison_lives > 0)
                {
                    self.lives = prison_lives;
                    self.waiting_to_revive = 1;
                    if(isDefined(level.compat_prev_player_damage_callbacks))
                    {
                        for(i = 0; i < level.compat_prev_player_damage_callbacks.size; i++)
                        {
                            self [[ level.compat_prev_player_damage_callbacks[i] ]]( self, self, 1000, 0, "MOD_SUICIDE", "none", self.origin, (0, 0, 1), "none", 0, 0 );
                        }
                    }
                    return;
                }
            }
            if(!self is_solo_lobby())
                self.tombstone_coop_pending_stash = self capture_tombstone_snapshot(true);
            self dodamage(self.health + 1000, self.origin);
        }
    }
}

whos_who_remove_perk()
{
    if(self hasPerk("specialty_finalstand"))
    {
        self unsetperk("specialty_finalstand");
        self.num_perks--;
        self maps\mp\zombies\_zm_perks::set_perk_clientfield("specialty_finalstand", 0);
    }
    self.hasperkspecialtychugabud = undefined;
    self.has_whos_who = false;
}

whos_who_bleed_timer(delay)
{
    wait(delay);

    if(isDefined(self.revivetrigger))
    {
        while(self.revivetrigger.beingrevived)
            wait 0.01;
    }

    self.bled_out = true;
    self notify("bleedout_time_over");
}

whos_who_cleanup_on_shadow_down(corpse, saved_lives)
{
    self endon("disconnect");

    while(isDefined(self.e_whos_who_corpse) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.afterlife))
        wait 0.1;

    if(!isDefined(self.e_whos_who_corpse))
        return;

    corpse_origin = corpse.origin;
    corpse_angles = corpse.angles;
    if(!maps\mp\zombies\_zm_utility::check_point_in_enabled_zone(corpse_origin, 1, getentarray("player_volume", "script_noteworthy")))
    {
        safe = self get_safe_respawn_point();
        corpse_origin = safe.origin;
        corpse_angles = safe.angles;
    }
    self setorigin(corpse_origin);
    self setplayerangles(corpse_angles);

    self.whos_who_active = false;
    self.e_whos_who_corpse = undefined;
    self whos_who_remove_perk();
    self.has_whos_who = false;
    self.can_buy_whos_who = true;
    self.fighters_fizz_saved_has_whos_who = false;
    self notify("whos_who_ended");
    self thread whos_who_corpse_cleanup(corpse, false);

    if(is_true(self.has_fighters_fizz))
    {
        self.whos_who_finishing = true;
        cur_primaries = self getweaponslistprimaries();
        if(isDefined(cur_primaries) && cur_primaries.size > 0)
            self.fighters_fizz_saved_weapons = cur_primaries;
        cur_w = self getcurrentweapon();
        if(isDefined(cur_w) && cur_w != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(cur_w))
            self.fighters_fizz_saved_active_weapon = cur_w;

        self.fighters_fizz_active = true;
        self fighters_fizz_prepare_lives(saved_lives);
        if(!isDefined(self.fighters_fizz_coop_snapshot))
            self.fighters_fizz_coop_snapshot = self capture_tombstone_snapshot(true);
        self allowstand(false);
        self allowcrouch(false);
        self allowprone(true);
        self setstance("prone");
        self setmovespeedscale(0.35);

        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        {
            self thread maps\mp\zombies\_zm_laststand::playerlaststand(undefined, undefined, 1000, "MOD_SUICIDE", "none", (1,0,0), "none", 0, 0);
        }
        self thread fighters_fizz_active_laststand();
    }
    else if(self is_solo_lobby() && is_true(self.has_tombstone))
    {
        self thread tombstone_solo_finish_after_shadow_down(saved_lives, corpse_origin);
    }
    else if(self is_solo_lobby() && ((getdvar("mapname") != "zm_prison" && (self hasPerk("specialty_quickrevive") || (isDefined(saved_lives) && saved_lives > 0))) || (getdvar("mapname") == "zm_prison" && self hasPerk("specialty_quickrevive"))))
    {
        self.whos_who_finishing = false;
        self.had_quickrevive = false;
        if(self hasPerk("specialty_quickrevive"))
        {
            self unsetperk("specialty_quickrevive");
            self.num_perks--;
            self maps\mp\zombies\_zm_perks::set_perk_clientfield("specialty_quickrevive", 0);
        }
        if(getdvar("mapname") == "zm_prison")
        {
            if(isDefined(self.motd_saved_afterlife_lives))
            {
                self.lives = self.motd_saved_afterlife_lives;
                self.motd_saved_afterlife_lives = undefined;
            }
            else if(isDefined(saved_lives))
            {
                self.lives = saved_lives;
            }
            self setclientfieldtoplayer("player_lives", self.lives);
        }
        else
        {
            self.lives = max(0, (isDefined(saved_lives) ? saved_lives : 1) - 1);
        }
        self maps\mp\zombies\_zm_laststand::auto_revive(self);
        playsoundatposition("evt_ww_appear", corpse_origin);
        playfx(level._effect["chugabud_revive_fx"], corpse_origin);
        self iprintlnbold("^3Killed in Shadow Mode! Solo Quick Revive activated!");
        self playsound("zmb_perks_packa_ready");
        self allowstand(true);
        self allowcrouch(true);
        self allowprone(true);
        self setstance("stand");
        if(!isDefined(self.tactiquilla_active_speed_scale))
        {
            expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
            self setmovespeedscale(expected_scale);
        }
        if(isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
        {
            self thread restore_external_custom_perks(self.whos_who_saved_ext_custom_perks);
            self.whos_who_saved_ext_custom_perks = undefined;
        }
    }
    else if(getdvar("mapname") == "zm_prison")
    {
        prison_lives = isDefined(saved_lives) ? saved_lives : (isDefined(self.lives) ? self.lives : 0);
        if(prison_lives > 0)
        {
            self.lives = prison_lives;
            self.waiting_to_revive = 1;
            flag_clear("wait_and_revive");
            self maps\mp\zombies\_zm_laststand::auto_revive(self);
            wait 0.05;
            if(isDefined(level.compat_prev_player_damage_callbacks))
            {
                for(i = 0; i < level.compat_prev_player_damage_callbacks.size; i++)
                {
                    self [[ level.compat_prev_player_damage_callbacks[i] ]]( self, self, 1000, 0, "MOD_SUICIDE", "none", self.origin, (0, 0, 1), "none", 0, 0 );
                }
            }
        }
    }
}

whos_who_corpse_cleanup(corpse, was_revived)
{
    if(!isDefined(corpse))
        return;

    if(!was_revived)
    {
        playsoundatposition("evt_ww_disappear", corpse.origin);
        playfx(level._effect["chugabud_bleedout_fx"], corpse.origin);
    }

    if(isDefined(corpse.revivetrigger))
    {
        corpse notify("stop_revive_trigger");
        corpse.revivetrigger delete();
        corpse.revivetrigger = undefined;
    }

    if(isDefined(corpse.revive_hud_elem))
    {
        corpse.revive_hud_elem destroy();
        corpse.revive_hud_elem = undefined;
    }

    if(isDefined(self.revive_hud))
    {
        self.revive_hud destroy();
        self.revive_hud = undefined;
    }

    wait 0.1;
    if(isDefined(corpse))
        corpse delete();
    self.e_whos_who_corpse = undefined;
}

whos_who_corpse_cleanup_on_spectator(player)
{
    self endon("death");
    player endon("disconnect");

    while(player.sessionstate != "spectator")
        wait 0.05;

    player.whos_who_finishing = false;
    player.whos_who_active = false;
    player.e_whos_who_corpse = undefined;
    if(!is_true(player.fighters_fizz_active))
    {
        player.has_fighters_fizz = false;
        player.fighters_fizz_active = false;
        level.no_end_game_check = undefined;
    }
    player whos_who_corpse_cleanup(self, false);
}

whos_who_corpse_revive_icon(player)
{
    self endon("death");
    if(!isDefined(player))
        return;
    height_offset = 30;
    hud_elem = newclienthudelem(player);
    self.revive_hud_elem = hud_elem;
    hud_elem.x = self.origin[0];
    hud_elem.y = self.origin[1];
    hud_elem.z = self.origin[2] + height_offset;
    hud_elem.alpha = 1;
    hud_elem.archived = 1;
    hud_elem setshader("waypoint_revive", 5, 5);
    hud_elem setwaypoint(1);
    hud_elem.hidewheninmenu = 1;
    hud_elem.immunetodemogamehudsettings = 1;

    while(isDefined(self.revive_hud_elem) && isDefined(player))
    {
        wait 0.5;
    }
    if(isDefined(hud_elem))
        hud_elem destroy();
}

whos_who_revive_hud_create()
{
    self.revive_hud = newclienthudelem(self);
    self.revive_hud.alignx = "center";
    self.revive_hud.aligny = "middle";
    self.revive_hud.horzalign = "center";
    self.revive_hud.vertalign = "bottom";
    self.revive_hud.y = -50;
    self.revive_hud.foreground = 1;
    self.revive_hud.font = "default";
    self.revive_hud.fontscale = 1.5;
    self.revive_hud.alpha = 0;
    self.revive_hud.color = ( 1, 1, 1 );
    self.revive_hud settext("");
    return self.revive_hud;
}

whos_who_downed_hud(total_time)
{
    self endon("disconnect");
    self endon("death");
    self endon("whos_who_ended");
    self endon("player_revived");

    if(!isDefined(total_time) || total_time <= 0)
        total_time = 45.0;

    time_left = int(total_time);

    hud_title = newclienthudelem(self);
    hud_title.alignx = "center";
    hud_title.aligny = "middle";
    hud_title.horzalign = "center";
    hud_title.vertalign = "middle";
    hud_title.font = "default";
    hud_title.y = 120;
    hud_title.foreground = true;
    hud_title.fontscale = 1.4;
    hud_title.alpha = 1;
    hud_title.color = (0.3, 0.75, 1);

    hud_sub = newclienthudelem(self);
    hud_sub.alignx = "center";
    hud_sub.aligny = "middle";
    hud_sub.horzalign = "center";
    hud_sub.vertalign = "middle";
    hud_sub.font = "default";
    hud_sub.y = 142;
    hud_sub.foreground = true;
    hud_sub.fontscale = 1.2;
    hud_sub.alpha = 1;
    hud_sub.color = (1, 1, 1);

    self thread whos_who_hud_cleanup(hud_title, hud_sub);

    while(isDefined(self.e_whos_who_corpse) && time_left > 0)
    {
        hud_title settext("^6[WHO'S WHO ACTIVE]^7 Revive your body! Time: ^1" + time_left + "^7s");
        hud_sub settext("^3Reach your downed clone before it bleeds out!");

        wait 1.0;
        time_left--;
    }

    if(isDefined(hud_title))
        hud_title destroy();
    if(isDefined(hud_sub))
        hud_sub destroy();
}

whos_who_hud_cleanup(hud_title, hud_sub)
{
    self waittill_any("disconnect", "death", "whos_who_ended", "player_revived");
    if(isDefined(hud_title))
        hud_title destroy();
    if(isDefined(hud_sub))
        hud_sub destroy();
}

process_punchcola_purchase()
{
    self process_perk_purchase("specialty_rof", self.punchcola_price, self.original_doubletap_machine_location, "zombie_perk_bottle_doubletap");
    self.punchcola_damage_level++;
    self.multi_punchcola_counter++;
    self.punchcola_price = self.starting_punchcola_price * self.multi_punchcola_counter;
    self.last_doubletap_purchase_time = GetTime();
    self iprintln("^1Punch-a-Cola Level " + (self.punchcola_damage_level - 1) + "\n^2Damage Multiplier: x" + self.punchcola_damage_level);
}

process_winters_wail_purchase()
{
    self process_perk_purchase("specialty_rof", self.winters_wail_price, self.original_doubletap_machine_location, "zombie_perk_bottle_doubletap", self.has_winters_wail);
    self.has_winters_wail = true;
    self.winters_wail_charges = 3;
    self.winters_wail_lock = false;
    self.last_doubletap_purchase_time = GetTime();
    self thread monitor_winters_wail();
    self iprintln("^2Winter's Wail Acquired! ^7[3 charges]\n^3Taking a hit while wounded triggers a frost blast that freezes zombies around you.\n^1Recharges over time, refills every round and with Max Ammo.");
}

process_doubletap_1_purchase()
{
    self process_perk_purchase("specialty_rof", self.doubletap_1_price, self.original_doubletap_machine_location, "zombie_perk_bottle_doubletap");
    self.has_doubletap_1 = true;
    self.doubletap_1_level++;
    self.doubletap_1_counter++;
    self.doubletap_1_price = self.starting_doubletap_1_price * self.doubletap_1_counter;
    self.last_doubletap_purchase_time = GetTime();

    rate_boost_pct = self.doubletap_1_level * 15;
    base_mult = 1.0;
    if(isDefined(level.default_weap_rate_mult) && level.default_weap_rate_mult > 0.0)
        base_mult = level.default_weap_rate_mult;

    mult = base_mult / (1.0 + (0.15 * self.doubletap_1_level));
    if(mult < 0.05)
        mult = 0.05;

    self setclientdvar("perk_weapRateMultiplier", "" + mult);
    setdvar("perk_weapRateMultiplier", mult);

    self iprintln("^3Multi-Double Tap 1.0 Level " + self.doubletap_1_level + "\n^2Fire Rate increased by +15 percent\n^3Total Fire Rate: +" + (self.doubletap_1_level * 15) + " percent faster!");
}

process_vigor_rush_purchase()
{
    self process_perk_purchase("specialty_rof", self.vigor_rush_price, self.original_doubletap_machine_location, "zombie_perk_bottle_doubletap");
    self.has_vigor_rush = true;
    if(!isDefined(self.vigor_rush_level))
        self.vigor_rush_level = 0;
    self.vigor_rush_level++;
    self.vigor_rush_price = 3000 * (self.vigor_rush_level + 1);
    self.last_doubletap_purchase_time = GetTime();

    dmg_mult = (self.vigor_rush_level <= 1) ? 1 : (2 * (self.vigor_rush_level - 1));
    self iprintln("^2Vigor Rush Level " + self.vigor_rush_level + "!\n^3Bullet explosive damage: x" + dmg_mult + " (" + (150 * dmg_mult) + " splash & bonus)!");
}

process_crusaders_ale_purchase()
{
    self process_perk_purchase("specialty_rof", self.crusaders_price, self.original_doubletap_machine_location, "zombie_perk_bottle_doubletap");
    self.has_crusaders_ale = true;
    if(!isDefined(self.crusaders_level))
        self.crusaders_level = 0;
    self.crusaders_level++;
    self.crusaders_price = 2000 * (self.crusaders_level + 1);
    self.last_doubletap_purchase_time = GetTime();

    pts_mult = 3 * self.crusaders_level;
    dmg_mult = 3 + (2 * (self.crusaders_level - 1));
    self iprintln("^2Crusaders Ale Level " + self.crusaders_level + "!\n^3Melee Points: x" + pts_mult + " | Knife Damage: x" + dmg_mult + "\n^1Kills have a chance to heal your shield and shield self-repairs between rounds!");
}

monitor_winters_wail()
{
    self endon("disconnect");
    self endon("death");

    self thread winters_wail_recharge();
    self thread winters_wail_round_refill();
    self thread winters_wail_maxammo_refill();
}

winters_wail_recharge()
{
    self endon("disconnect");
    self endon("death");

    while(self.has_winters_wail)
    {
        wait 60;
        if(self.has_winters_wail && self.winters_wail_charges < 3)
        {
            self.winters_wail_charges++;
            self iprintln("^2Winter's Wail:^7 charge restored ^3[" + self.winters_wail_charges + "/3]");
        }
    }
}

winters_wail_round_refill()
{
    self endon("disconnect");
    self endon("death");

    last_round = level.round_number;

    while(self.has_winters_wail)
    {
        if(level.round_number != last_round)
        {
            last_round = level.round_number;
            if(self.winters_wail_charges < 3)
            {
                self.winters_wail_charges = 3;
                self iprintln("^2Winter's Wail:^7 charges restored ^3[3/3]");
            }
        }
        wait 0.5;
    }
}

winters_wail_maxammo_refill()
{
    self endon("disconnect");
    self endon("death");

    while(self.has_winters_wail)
    {
        self waittill("zmb_max_ammo");
        if(self.has_winters_wail)
        {
            if(self.winters_wail_charges < 3)
            {
                self.winters_wail_charges = 3;
                self iprintln("^2Winter's Wail:^7 charges restored ^3[3/3]");
            }
        }
    }
}

winters_wail_cooldown()
{
    self notify("winters_wail_cooldown_started");
    self endon("winters_wail_cooldown_started");
    self endon("disconnect");
    self endon("death");

    self.winters_wail_lock = true;
    wait 5;
    self.winters_wail_lock = false;
}

winters_wail_blast()
{
    self.winters_wail_charges--;
    self thread winters_wail_cooldown();

    self thread play_winters_wail_blast_fx();

    earthquake(0.35, 0.8, self.origin, 1000);
    self playsound("evt_ww_appear");
    self iprintln("^3Winter's Wail frost blast! ^7[" + self.winters_wail_charges + "/3]");

    zombies = getAiArray(level.zombie_team);
    foreach(z in zombies)
    {
        if(distance(self.origin, z.origin) < 225)
        {
            z doDamage(100 + level.round_number * 20, z.origin, self);
            z thread winters_wail_freeze();
        }
    }
}

play_winters_wail_blast_fx()
{
    playfx(level._effect["winters_wail"], self.origin);
    playfx(level._effect["powerup_grabbed_wave"], self.origin);
    playfx(level._effect["winters_wail_eyes"], self.origin + (0, 0, 30));

    offsets = array(
        (50, 0, 10),
        (-50, 0, 10),
        (0, 50, 10),
        (0, -50, 10),
        (35, 35, 15),
        (-35, -35, 15),
        (35, -35, 15),
        (-35, 35, 15)
    );

    foreach(offset in offsets)
    {
        playfx(level._effect["winters_wail"], self.origin + offset);
        playfx(level._effect["winters_wail_eyes"], self.origin + offset);
    }
}

winters_wail_emergency_invulnerability(duration)
{
    self notify("winters_wail_invuln_started");
    self endon("winters_wail_invuln_started");
    self endon("disconnect");
    self endon("death");

    self.winters_wail_invulnerable = true;
    wait duration;
    self.winters_wail_invulnerable = false;
}

winters_wail_freeze()
{
    self endon("death");

    self.is_frozen = true;
    playfxontag(level._effect["winters_wail_eyes"], self, "J_SpineUpper");

    if(!isDefined(self.zombie_move_speed))
        return;

    if(!isDefined(self.zombie_move_speed_original))
        self.zombie_move_speed_original = self.zombie_move_speed;

    self notify("stop_find_flesh");
    self notify("zombie_acquire_enemy");
    self.ignoreall = 1;

    anchor = spawn("script_origin", self.origin);
    anchor.angles = self.angles;
    self linkto(anchor);

    self thread winters_wail_anchor_cleanup(anchor);

    wait 3;

    self.is_frozen = false;
    if(isDefined(anchor))
    {
        self unlink();
        anchor delete();
    }

    self.ignoreall = 0;
    self set_zombie_run_cycle("walk");
    self.zombie_move_speed = "walk";
    self thread maps\mp\zombies\_zm_ai_basic::find_flesh();
    wait 4;

    if(isDefined(self.zombie_move_speed_original))
    {
        self set_zombie_run_cycle(self.zombie_move_speed_original);
        self.zombie_move_speed = self.zombie_move_speed_original;
        self.zombie_move_speed_original = undefined;
    }
}

winters_wail_anchor_cleanup(anchor)
{
    self waittill("death");
    if(isDefined(anchor))
        anchor delete();
}

perk_bought_check()
{
    self endon("death");
    self endon("disconnect");
    self thread monitor_perk_status();
    
    for(;;)
    {
        self.perk_reminder = self.num_perks;
        self waittill("perk_acquired");
        
        if(self hasPerk("specialty_additionalprimaryweapon") && !isDefined(self.original_mule_kick_machine_location))
        {
            self.original_mule_kick_machine_location = self get_player_perk_machine_location("mule_kick");
            self.last_mule_kick_purchase_time = GetTime() - 1000;
            self.can_buy_multi_mule = true;
        }
        
        if(self hasPerk("specialty_armorvest") && !isDefined(self.original_jugger_machine_location))
        {
            self.original_jugger_machine_location = self get_player_perk_machine_location("jugger");
            self.last_jugger_purchase_time = GetTime() - 1000;
            self.can_buy_multi_jugger = true;
            self.can_buy_vulture = true;
            self.can_buy_ethereal_razor = true;
            self.can_buy_dam_a_nade = true;
            if(self.timeslip_level < 2)
                self.can_buy_timeslip = true;
            if(self.guardian_angel_level < 2)
                self.can_buy_guardian_angel = true;
        }
        
        if(self hasPerk("specialty_longersprint") && !isDefined(self.original_staminup_machine_location))
        {
            self.original_staminup_machine_location = self get_player_perk_machine_location("staminup");
            self.last_staminup_purchase_time = GetTime() - 1000;
            self.can_buy_jetpack = true;
            self.can_buy_staminup = true;
            self.can_buy_bandolier_bandit = true;
            if(!is_true(self.has_blood_bullets))
                self.can_buy_blood_bullets = true;
            if(!is_true(self.has_nitrogen_cooled))
                self.can_buy_nitrogen_cooled = true;
        }
        
        if(self hasPerk("specialty_fastreload") && !isDefined(self.original_speedcola_machine_location))
        {
            self.original_speedcola_machine_location = self get_player_perk_machine_location("speedcola");
            self.last_speedcola_purchase_time = GetTime() - 1000;
            self.can_buy_pointcrusher = true;
            self.can_buy_speedcola = true;
            if(!is_true(self.has_tombstone))
                self.can_buy_tombstone = true;
            if(!isDefined(self.cashback_level) || self.cashback_level < 4)
                self.can_buy_cashback = true;
            if(!isDefined(self.tactiquilla_level) || self.tactiquilla_level < 2)
                self.can_buy_tactiquilla = true;
        }
        
        if(self hasPerk("specialty_quickrevive") && !isDefined(self.original_quickrevive_machine_location))
        {
            self.original_quickrevive_machine_location = self get_player_perk_machine_location("quickrevive");
            self.last_quickrevive_purchase_time = GetTime() - 1000;
            self.can_buy_muscle_milk = true;
            self.can_buy_whos_who = true;
            self.can_buy_repairman = true;
            if(!is_true(self.has_fighters_fizz))
                self.can_buy_fighters_fizz = true;
            if(!is_true(self.has_no_bear_brew))
                self.can_buy_no_bear_brew = true;
            else if(!is_true(self.has_no_bear_brew_upgrade))
                self.can_buy_no_bear_brew_upgrade = true;
            if(self.pack_a_box_level < 5)
                self.can_buy_pack_a_box = true;
        }

        if(self hasPerk("specialty_rof") && !isDefined(self.original_doubletap_machine_location))
        {
            self.original_doubletap_machine_location = self get_player_perk_machine_location("doubletap");
            self.last_doubletap_purchase_time = GetTime() - 1000;
            if(!isDefined(self.punchcola_damage_level)) self.punchcola_damage_level = 1;
            self.can_buy_punchcola = true;
            self.can_buy_winters_wail = true;
            self.can_buy_doubletap_1 = true;
            self.can_buy_vigor_rush = true;
            self.can_buy_crusaders_ale = true;
        }
        
        n = 1;
        if(!(self.num_perks > self.perk_reminder))
        {
            n = (self.num_perks - self.perk_reminder);
            self.num_perks = (self.perk_reminder + n);
        }
        self.perk_reminder = self.num_perks;
        self.perk_count += n;
    }
}

monitor_perk_status()
{
    self endon("death");
    self endon("disconnect");
    
    while(true)
    {
        if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || is_true(self.fighters_fizz_active) || is_true(self.fighters_fizz_running) || is_true(self.fighters_fizz_restoring) || is_true(self.whos_who_finishing) || is_true(self.tombstone_solo_active))
        {
            wait 0.2;
            continue;
        }

        if (!is_true(self.keep_perks) && !isDefined(self.e_whos_who_corpse))
        {
            // Mule Kick
            if(!self hasPerk("specialty_additionalprimaryweapon"))
            {
                if(self is_perk_paused("specialty_additionalprimaryweapon") || (is_true(self.had_mule_kick) && !is_perk_machine_powered("specialty_additionalprimaryweapon")))
                {
                    if(isDefined(self.current_mule_kick_trigger))
                    {
                        self.current_mule_kick_trigger delete();
                        self.current_mule_kick_trigger = undefined;
                    }
                }
                else
                {
                    self.had_mule_kick = false;
                    self.multi_mule_kick_counter = 1;
                    self.mule_kick_price = self.starting_mule_kick_price;
                    self.original_mule_kick_machine_location = undefined;
                    self.last_mule_kick_purchase_time = 0;
                    self.weapon_limit_counter = 3;
                    self.can_buy_multi_mule = false;
                    if(isDefined(self.current_mule_kick_trigger))
                    {
                        self.current_mule_kick_trigger delete();
                        self.current_mule_kick_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_mule_kick = true;
                if(!isDefined(self.original_mule_kick_machine_location))
                    self.original_mule_kick_machine_location = self get_player_perk_machine_location("mule_kick");
                if(GetTime() - self.last_mule_kick_purchase_time >= 1000)
                    self.can_buy_multi_mule = true;
            }
            
            // Juggernog
            if(!self hasPerk("specialty_armorvest"))
            {
                if(self is_perk_paused("specialty_armorvest") || (is_true(self.had_juggernog) && !is_perk_machine_powered("specialty_armorvest")))
                {
                    if(isDefined(self.current_jugger_trigger))
                    {
                        self.current_jugger_trigger delete();
                        self.current_jugger_trigger = undefined;
                    }
                }
                else
                {
                    self.had_juggernog = false;
                    self.multi_juggernog_counter = 1;
                    self.jugger_price = self.starting_jugger_price;
                    self.has_vulture = false;
                    self.vulture_level = 0;
                    self.vulture_price = 3000;
                    self.can_buy_vulture = false;
                    self.can_buy_multi_jugger = false;
                    self.has_ethereal_razor = false;
                    self.ethereal_razor_level = 0;
                    self.ethereal_razor_price = 3000;
                    self.can_buy_ethereal_razor = false;
                    self.has_dam_a_nade = false;
                    self.dam_a_nade_level = 0;
                    self.dam_a_nade_price = 2500;
                    self.can_buy_dam_a_nade = false;
                    self.has_timeslip = false;
                    self.timeslip_level = 0;
                    self.timeslip_price = 2500;
                    self.timeslip_upgrade_price = 1500;
                    self.can_buy_timeslip = false;
                    self.has_guardian_angel = false;
                    self.guardian_angel_level = 0;
                    self.guardian_angel_price = 4000;
                    self.guardian_angel_upgrade_price = 2000;
                    self.can_buy_guardian_angel = false;
                    self.guardian_angel_active = false;
                    self.guardian_angel_charging = false;
                    self.guardian_angel_buffer_active = false;
                    self.original_jugger_machine_location = undefined;
                    self.last_jugger_purchase_time = 0;
                    if(isDefined(self.current_jugger_trigger))
                    {
                        self.current_jugger_trigger delete();
                        self.current_jugger_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_juggernog = true;
                if(!isDefined(self.original_jugger_machine_location))
                    self.original_jugger_machine_location = self get_player_perk_machine_location("jugger");
                self.can_buy_multi_jugger = true;
                self.can_buy_vulture = true;
                self.can_buy_ethereal_razor = true;
                self.can_buy_dam_a_nade = true;
                if(self.timeslip_level < 2)
                    self.can_buy_timeslip = true;
                if(self.guardian_angel_level < 2)
                    self.can_buy_guardian_angel = true;

                if(isDefined(self.multi_juggernog_counter) && self.multi_juggernog_counter > 1)
                {
                    min_health = 250 + ((self.multi_juggernog_counter - 1) * 150);
                    if(self.maxhealth < min_health)
                    {
                        self.maxhealth = min_health;
                        self.health = self.maxhealth;
                    }
                }
            }
            
            // Stamin-Up
            if(!self hasPerk("specialty_longersprint"))
            {
                if(self is_perk_paused("specialty_longersprint") || (is_true(self.had_staminup) && !is_perk_machine_powered("specialty_longersprint")))
                {
                    if(isDefined(self.current_staminup_trigger))
                    {
                        self.current_staminup_trigger delete();
                        self.current_staminup_trigger = undefined;
                    }
                }
                else
                {
                    self.had_staminup = false;
                    self.has_jetpack = false;
                    self.multi_staminup_counter = 0;
                    self.starting_staminup_price = 2000;
                    self.staminup_price = self.starting_staminup_price;
                    self.can_buy_jetpack = false;
                    self.can_buy_staminup = false;
                    self.has_bandolier_bandit = false;
                    self.bandolier_bandit_level = 0;
                    self.bandolier_bandit_price = 3000;
                    self.can_buy_bandolier_bandit = false;
                    self.bandolier_stash = [];
                    if(isDefined(self.bandolier_hud))
                    {
                        self.bandolier_hud destroy();
                        self.bandolier_hud = undefined;
                    }
                    self.has_blood_bullets = false;
                    self.can_buy_blood_bullets = false;
                    self.has_nitrogen_cooled = false;
                    self.can_buy_nitrogen_cooled = false;
                    if(!isDefined(self.tactiquilla_active_speed_scale))
                    {
                        self setmovespeedscale(1.0);
                    }
                    self unsetperk("specialty_unlimitedsprint");
                    self setclientdvar("player_sprintTime", "4.0");
                    self setclientdvar("player_sprintUnlimited", "0");
                    self.original_staminup_machine_location = undefined;
                    self.last_staminup_purchase_time = 0;
                    if(isDefined(self.current_staminup_trigger))
                    {
                        self.current_staminup_trigger delete();
                        self.current_staminup_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_staminup = true;
                if(!isDefined(self.original_staminup_machine_location))
                    self.original_staminup_machine_location = self get_player_perk_machine_location("staminup");
                self.can_buy_jetpack = true;
                self.can_buy_staminup = true;
                self.can_buy_bandolier_bandit = true;
                if(!is_true(self.has_blood_bullets))
                    self.can_buy_blood_bullets = true;
                if(!is_true(self.has_nitrogen_cooled))
                    self.can_buy_nitrogen_cooled = true;

                if(isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
                {
                    if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.fighters_fizz_active))
                    {
                        if((!isDefined(self.n_move_scale) || self.n_move_scale >= 1.0) && !isDefined(self.tactiquilla_active_speed_scale))
                        {
                            expected_scale = 1.0 + (0.10 * self.multi_staminup_counter);
                            self setmovespeedscale(expected_scale);
                        }
                    }
                    if(!self hasperk("specialty_unlimitedsprint"))
                    {
                        self setperk("specialty_unlimitedsprint");
                        self setclientdvar("player_sprintUnlimited", "1");
                        self setclientdvar("player_sprintTime", "999.0");
                    }
                }
            }
            
            // Speed Cola
            if(!self hasPerk("specialty_fastreload"))
            {
                if(self is_perk_paused("specialty_fastreload") || (is_true(self.had_speedcola) && !is_perk_machine_powered("specialty_fastreload")))
                {
                    if(isDefined(self.current_speedcola_trigger))
                    {
                        self.current_speedcola_trigger delete();
                        self.current_speedcola_trigger = undefined;
                    }
                }
                else
                {
                    self.had_speedcola = false;
                    self.multi_pointcrusher_counter = 0;
                    self.pointcrusher_price = self.starting_pointcrusher_price;
                    self.point_multiplier = 1;
                    self.multi_speedcola_counter = 0;
                    self.speedcola_price = self.starting_speedcola_price;
                    self.can_buy_pointcrusher = false;
                    self.can_buy_speedcola = false;
                    self.has_tombstone = false;
                    self.tombstone_price = 2000;
                    self.can_buy_tombstone = false;
                    self.has_cashback = false;
                    self.cashback_level = 0;
                    self.cashback_price = 3000;
                    self.can_buy_cashback = false;
                    self.has_tactiquilla = false;
                    self.tactiquilla_level = 0;
                    self.tactiquilla_price = 2000;
                    self.tactiquilla_upgrade_price = 1500;
                    self.can_buy_tactiquilla = false;
                    self.tactiquilla_active_speed_scale = undefined;
                    self tactiquilla_restore_reload_sprint();
                    self unsetperk("specialty_sprintrecovery");
                    if(isDefined(level.default_weap_reload_mult))
                    {
                        self setclientdvar("perk_weapReloadMultiplier", "" + level.default_weap_reload_mult);
                        setdvar("perk_weapReloadMultiplier", level.default_weap_reload_mult);
                    }
                    self.original_speedcola_machine_location = undefined;
                    self.last_speedcola_purchase_time = 0;
                    if(isDefined(self.current_speedcola_trigger))
                    {
                        self.current_speedcola_trigger delete();
                        self.current_speedcola_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_speedcola = true;
                if(!isDefined(self.original_speedcola_machine_location))
                    self.original_speedcola_machine_location = self get_player_perk_machine_location("speedcola");
                self.can_buy_pointcrusher = true;
                self.can_buy_speedcola = true;
                if(!is_true(self.has_tombstone))
                    self.can_buy_tombstone = true;
                if(!isDefined(self.cashback_level) || self.cashback_level < 4)
                    self.can_buy_cashback = true;
                if(!isDefined(self.tactiquilla_level) || self.tactiquilla_level < 2)
                    self.can_buy_tactiquilla = true;

                if(isDefined(self.multi_speedcola_counter) && self.multi_speedcola_counter > 0)
                {
                    base_mult = 0.5;
                    if(isDefined(level.default_weap_reload_mult) && level.default_weap_reload_mult > 0.0)
                        base_mult = level.default_weap_reload_mult;
                    mult = base_mult / (1.0 + (0.20 * self.multi_speedcola_counter));
                    if(mult < 0.05) mult = 0.05;
                    self setclientdvar("perk_weapReloadMultiplier", "" + mult);
                }
            }
            
            // Quick Revive
            if(!self hasPerk("specialty_quickrevive"))
            {
                if(self is_perk_paused("specialty_quickrevive") || (is_true(self.had_quickrevive) && !is_perk_machine_powered("specialty_quickrevive")) || (getdvar("mapname") == "zm_prison" && (is_true(self.keep_perks) || isDefined(self.e_whos_who_corpse))))
                {
                    if(isDefined(self.current_quickrevive_trigger))
                    {
                        self.current_quickrevive_trigger delete();
                        self.current_quickrevive_trigger = undefined;
                    }
                }
                else
                {
                    self.had_quickrevive = false;
                    self.has_muscle_milk = false;
                    self.has_whos_who = false;
                    self.has_fighters_fizz = false;
                    self.fighters_fizz_price = 3500;
                    self.can_buy_muscle_milk = false;
                    self.can_buy_whos_who = false;
                    self.can_buy_fighters_fizz = false;
                    self.has_no_bear_brew = false;
                    self.no_bear_brew_price = 2000;
                    self.can_buy_no_bear_brew = false;
                    self.has_no_bear_brew_upgrade = false;
                    self.no_bear_brew_upgrade_price = 2000;
                    self.can_buy_no_bear_brew_upgrade = false;
                    self.can_move_box_this_round = false;
                    self.has_pack_a_box = false;
                    self.pack_a_box_level = 0;
                    self.pack_a_box_price = 2500;
                    self.can_buy_pack_a_box = false;
                    self.has_repairman = false;
                    self.repairman_level = 0;
                    self.repairman_price = 2000;
                    self.can_buy_repairman = false;
                    self.original_quickrevive_machine_location = undefined;
                    self.last_quickrevive_purchase_time = 0;
                    if(isDefined(self.current_quickrevive_trigger))
                    {
                        self.current_quickrevive_trigger delete();
                        self.current_quickrevive_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_quickrevive = true;
                if(!isDefined(self.original_quickrevive_machine_location))
                    self.original_quickrevive_machine_location = self get_player_perk_machine_location("quickrevive");
                self.can_buy_muscle_milk = true;
                self.can_buy_whos_who = true;
                self.can_buy_repairman = true;
                if(!is_true(self.has_fighters_fizz))
                    self.can_buy_fighters_fizz = true;
                if(!is_true(self.has_no_bear_brew))
                    self.can_buy_no_bear_brew = true;
                else if(!is_true(self.has_no_bear_brew_upgrade))
                    self.can_buy_no_bear_brew_upgrade = true;
                if(self.pack_a_box_level < 5)
                    self.can_buy_pack_a_box = true;
            }

            // Double Tap
            if(!self hasPerk("specialty_rof"))
            {
                if(self is_perk_paused("specialty_rof") || (is_true(self.had_doubletap) && !is_perk_machine_powered("specialty_rof")))
                {
                    if(isDefined(self.current_doubletap_trigger))
                    {
                        self.current_doubletap_trigger delete();
                        self.current_doubletap_trigger = undefined;
                    }
                }
                else
                {
                    self.had_doubletap = false;
                    self.multi_punchcola_counter = 1;
                    self.punchcola_price = self.starting_punchcola_price;
                    self.punchcola_damage_level = 1;
                    self.has_winters_wail = false;
                    self.winters_wail_charges = 0;
                    self.winters_wail_lock = false;
                    self.can_buy_punchcola = false;
                    self.can_buy_winters_wail = false;
                    self.has_doubletap_1 = false;
                    self.doubletap_1_counter = 1;
                    self.doubletap_1_price = self.starting_doubletap_1_price;
                    self.doubletap_1_level = 0;
                    self.can_buy_doubletap_1 = false;
                    self.has_vigor_rush = false;
                    self.vigor_rush_level = 0;
                    self.vigor_rush_price = 3000;
                    self.can_buy_vigor_rush = false;
                    self.has_crusaders_ale = false;
                    self.crusaders_level = 0;
                    self.crusaders_price = 2000;
                    self.can_buy_crusaders_ale = false;
                    if(isDefined(level.default_weap_rate_mult))
                    {
                        self setclientdvar("perk_weapRateMultiplier", "" + level.default_weap_rate_mult);
                        setdvar("perk_weapRateMultiplier", level.default_weap_rate_mult);
                    }
                    self.original_doubletap_machine_location = undefined;
                    self.last_doubletap_purchase_time = 0;
                    if(isDefined(self.current_doubletap_trigger))
                    {
                        self.current_doubletap_trigger delete();
                        self.current_doubletap_trigger = undefined;
                    }
                }
            }
            else
            {
                self.had_doubletap = true;
                if(!isDefined(self.original_doubletap_machine_location))
                    self.original_doubletap_machine_location = self get_player_perk_machine_location("doubletap");
                self.can_buy_punchcola = true;
                self.can_buy_winters_wail = true;
                self.can_buy_doubletap_1 = true;
                self.can_buy_vigor_rush = true;
                self.can_buy_crusaders_ale = true;
                if(isDefined(self.doubletap_1_level) && self.doubletap_1_level > 0)
                {
                    base_mult = 1.0;
                    if(isDefined(level.default_weap_rate_mult) && level.default_weap_rate_mult > 0.0)
                        base_mult = level.default_weap_rate_mult;
                    mult = base_mult / (1.0 + (0.15 * self.doubletap_1_level));
                    if(mult < 0.05) mult = 0.05;
                    self setclientdvar("perk_weapRateMultiplier", "" + mult);
                    setdvar("perk_weapRateMultiplier", mult);
                }
            }
        }
        
        wait 0.5;
    }
}

player_has_custom_perk(perk)
{
    if(isDefined(self.perkarray))
    {
        for(i = 0; i < self.perkarray.size; i++)
        {
            if(isDefined(self.perkarray[i]) && isDefined(self.perkarray[i].name) && self.perkarray[i].name == perk)
                return true;
        }
    }
    return false;
}

append_custom_zm_perks(perks)
{
    if(!isDefined(perks))
        perks = [];
    if(!isDefined(level._custom_perks))
        return perks;
    keys = getarraykeys(level._custom_perks);
    if(!isDefined(keys))
        return perks;
    for(i = 0; i < keys.size; i++)
    {
        cp = keys[i];
        if(!isDefined(cp) || cp == "specialty_finalstand" || !self hasPerk(cp))
            continue;
        already = false;
        for(j = 0; j < perks.size; j++)
        {
            if(perks[j] == cp)
            {
                already = true;
                break;
            }
        }
        if(!already)
            perks[perks.size] = cp;
    }
    return perks;
}

capture_external_custom_perks()
{
    list = [];
    if(!isDefined(self.perkarray) || self.perkarray.size == 0)
        return list;
    for(i = 0; i < self.perkarray.size; i++)
    {
        elem = self.perkarray[i];
        if(!isDefined(elem) || !isDefined(elem.name) || elem.name == "")
            continue;
        already = false;
        for(j = 0; j < list.size; j++)
        {
            if(list[j] == elem.name)
            {
                already = true;
                break;
            }
        }
        if(!already)
            list[list.size] = elem.name;
    }
    return list;
}

ext_custom_perk_drawshader(shader, x, y, width, height, color, alpha, sort)
{
    hud = newclienthudelem(self);
    hud.elemtype = "icon";
    hud.color = color;
    hud.alpha = alpha;
    hud.sort = sort;
    hud.children = [];
    hud.hidewheninmenu = 1;
    hud setparent(level.uiparent);
    hud setshader(shader, width, height);
    hud.x = x;
    hud.y = y;
    return hud;
}

add_ext_perk_shader_pair(perk, x, y, front_shader, front_size, front_color, back_color)
{
    back = self ext_custom_perk_drawshader("specialty_marathon_zombies", x, y, 24, 24, back_color, 100, 0);
    front = self ext_custom_perk_drawshader(front_shader, x, y, front_size, front_size, front_color, 100, 0);
    front.name = perk;
    back.name = perk;
    self.perkarray[self.perkarray.size] = front;
    self.perkarray[self.perkarray.size] = back;
    if(!isDefined(self.num_perks))
        self.num_perks = 0;
    self.num_perks++;
    pair = [];
    pair[0] = front;
    pair[1] = back;
    return pair;
}

restore_external_custom_perks(perk_names)
{
    self endon("disconnect");
    self endon("death");

    if(!isDefined(perk_names) || perk_names.size == 0)
        return;

    // Wait a frame so external perk HUD counters settle after vanilla give_perk calls
    wait 0.05;

    if(!isDefined(self.perkarray))
        self.perkarray = [];

    vanilla_count = isDefined(self.perk_hud) ? self.perk_hud.size : self.num_perks;
    if(!isDefined(vanilla_count))
        vanilla_count = 0;

    mapname = getdvar("mapname");
    y = (mapname == "zm_buried" || mapname == "zm_tomb") ? 320 : 350;
    self.perk_count = vanilla_count;

    for(i = 0; i < perk_names.size; i++)
    {
        perk = perk_names[i];
        if(!isDefined(perk) || perk == "" || self player_has_custom_perk(perk))
            continue;

        for(j = 0; j < self.perkarray.size; j++)
        {
            if(isDefined(self.perkarray[j]))
                self.perkarray[j].x += 30;
        }

        x = -408 + (self.perk_count * 30);
        self restore_single_external_custom_perk(perk, x, y);
    }

    self.perk_reminder = self.num_perks;
}

restore_single_external_custom_perk(perk, x, y)
{
    if(perk == "Downers_Delight")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "waypoint_revive", 23, (0, 1, 1), (0, 0, 0));
        self.perk1front = pair[0];
        self.perk1back = pair[1];
        self thread ext_downers_delight_think();
    }
    else if(perk == "MULE")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "menu_mp_weapons_1911", 22, (0, 1, 0), (0, 0, 0));
        self.perk2front = pair[0];
        self.perk2back = pair[1];
    }
    else if(perk == "PHD_FLOPPER")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "hud_grenadeicon", 23, (1, 0, 1), (0, 0, 0));
        self.perk3front = pair[0];
        self.perk3back = pair[1];
    }
    else if(perk == "Victorious_Tortoise")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_2", 23, (1, 1, 1), (0, 200, 0));
        self.perk4front = pair[0];
        self.perk4back = pair[1];
        self thread ext_victorious_tortoise_think();
    }
    else if(perk == "ELECTRIC_CHERRY")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_5", 23, (1, 1, 1), (0, 0, 200));
        self.perk5front = pair[0];
        self.perk5back = pair[1];
        self thread ext_electric_cherry_think();
    }
    else if(perk == "THUNDER_WALL")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_5_ded", 23, (1, 1, 1), (0, 0, 0));
        self.perk6front = pair[0];
        self.perk6back = pair[1];
        self thread ext_thunder_wall_think();
    }
    else if(perk == "Executioners_Edge")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_4_ded", 23, (1, 1, 1), (200, 0, 0));
        self.perk7front = pair[0];
        self.perk7back = pair[1];
    }
    else if(perk == "Ammo_Regen")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "menu_mp_lobby_icon_customgamemode", 23, (1, 1, 1), (0, 0, 0));
        self.perk8front = pair[0];
        self.perk8back = pair[1];
        self thread ext_ammo_regen_think();
        self thread ext_grenades_regen_think();
    }
    else if(perk == "Burn_Heart")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "faction_cdc", 23, (1, 1, 1), (200, 0, 0));
        self.perk9front = pair[0];
        self.perk9back = pair[1];
        self.ignore_lava_damage = 1;
    }
    else if(perk == "Dying_Wish")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_5", 23, (1, 1, 1), (200, 0, 0));
        self.perk10front = pair[0];
        self.perk10back = pair[1];
        self thread ext_dying_wish_think();
    }
    else if(perk == "WIDOWS_WINE")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_3", 23, (1, 1, 1), (0, 0, 0));
        self.perk11front = pair[0];
        self.perk11back = pair[1];
    }
    else if(perk == "Rampage")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "specialty_instakill_zombies", 23, (1, 1, 1), (0, 0, 0));
        self.perk12front = pair[0];
        self.perk12back = pair[1];
        self thread ext_rampage_think();
    }
    else if(perk == "Bloodthirst")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_4", 23, (1, 1, 1), (0, 0, 0));
        self.perk13front = pair[0];
        self.perk13back = pair[1];
    }
    else if(perk == "Guarding_Strike")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_1", 23, (1, 1, 1), (0, 0, 0));
        self.perk14front = pair[0];
        self.perk14back = pair[1];
        self thread ext_guarding_strike_think();
    }
    else if(perk == "Headshot_Mayhem")
    {
        pair = self add_ext_perk_shader_pair(perk, x, y, "killiconheadshot", 23, (1, 1, 1), (0, 0, 0));
        self.perk15front = pair[0];
        self.perk15back = pair[1];
    }
    else
    {
        self add_ext_perk_shader_pair(perk, x, y, "zombies_rank_1", 23, (1, 1, 1), (0, 0, 0));
    }
}

ext_downers_delight_think()
{
    self endon("disconnect");
    level endon("end_game");
    self endon("stopcustomperk");
    self notify("ext_downers_delight_singleton");
    self endon("ext_downers_delight_singleton");

    for(;;)
    {
        self waittill("player_downed");
        if(!self player_has_custom_perk("Downers_Delight"))
            break;
        self playsound("zmb_phdflop_explo");
        explosionfx = isDefined(level._effect["fx_default_explosion"]) ? level._effect["fx_default_explosion"] : level._effect["divetonuke_groundhit"];
        if(isDefined(explosionfx))
            playfx(explosionfx, self.origin, anglestoforward((0, 45, 55)));
        RadiusDamage(self.origin, 150, 600, 400, self);
        wait 0.1;
    }
}

ext_victorious_tortoise_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_victorious_tortoise_singleton");
    self endon("ext_victorious_tortoise_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("Victorious_Tortoise"))
            break;
        if(self getcurrentweapon() == "riotshield_zm")
        {
            self enableInvulnerability();
            if(!isDefined(self.shielddamagetaken))
                self.shielddamagetaken = 0;
            self.shielddamagetaken += 100;
            wait 0.9;
        }
        else
        {
            self disableInvulnerability();
        }
        wait 0.1;
    }
}

ext_electric_cherry_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_electric_cherry_singleton");
    self endon("ext_electric_cherry_singleton");

    for(;;)
    {
        self waittill("reload_start");
        if(!self player_has_custom_perk("ELECTRIC_CHERRY"))
            break;
        if(isDefined(level._effect["poltergeist"]))
            playfxontag(level._effect["poltergeist"], self, "J_SpineUpper");
        self EnableInvulnerability();
        RadiusDamage(self.origin, 120, 200, 100, self);
        self DisableInvulnerability();
        self playsound("zmb_turbine_explo");
        wait 1;
    }
}

ext_thunder_wall_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_thunder_wall_singleton");
    self endon("ext_thunder_wall_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("THUNDER_WALL"))
            break;
        self.thunder_wall_on_cooldown = 0;
        if(isDefined(self.perk6back)) self.perk6back.alpha = 1;
        if(isDefined(self.perk6front)) self.perk6front.alpha = 1;
        self waittill("thunder_wall_activation");
        if(isDefined(self.perk6back)) self.perk6back.alpha = 0.3;
        if(isDefined(self.perk6front)) self.perk6front.alpha = 0.4;
        self.thunder_wall_on_cooldown = 1;
        wait 180;
    }
}

ext_ammo_regen_think()
{
    self endon("disconnect");
    level endon("end_game");
    self endon("stopcustomperk");
    self notify("ext_ammo_regen_singleton");
    self endon("ext_ammo_regen_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("Ammo_Regen"))
            break;
        weapons = self GetWeaponsList();
        foreach(weapon in weapons)
        {
            if(self GetFractionMaxAmmo(weapon) == 1)
            {
                wait 0.1;
                continue;
            }
            if(weapon != "time_bomb_zm" && weapon != "frag_grenade_zm" && weapon != "cymbal_monkey_zm" && weapon != "time_bomb_detonator_zm")
            {
                stockcount = self GetWeaponAmmoStock(weapon);
                self SetWeaponAmmoStock(weapon, stockcount + 1);
            }
            wait 0.1;
        }
        wait 1;
    }
}

ext_grenades_regen_think()
{
    self endon("disconnect");
    level endon("end_game");
    self endon("stopcustomperk");
    self notify("ext_grenades_regen_singleton");
    self endon("ext_grenades_regen_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("Ammo_Regen"))
            break;
        grenades = self get_player_lethal_grenade();
        if(isDefined(grenades) && grenades != "" && self hasweapon(grenades))
        {
            grenade_count = self getweaponammoclip(grenades);
            if(grenade_count < 4)
                self setweaponammoclip(grenades, grenade_count + 1);
        }
        tactical_grenades = self get_player_tactical_grenade();
        if(isDefined(tactical_grenades) && tactical_grenades != "" && self hasweapon(tactical_grenades))
        {
            tactical_grenade_count = self getweaponammoclip(tactical_grenades);
            if(tactical_grenade_count < 3)
                self setweaponammoclip(tactical_grenades, tactical_grenade_count + 1);
        }
        wait 60;
    }
}

ext_dying_wish_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_dying_wish_singleton");
    self endon("ext_dying_wish_singleton");

    if(!isDefined(self.dying_wish_uses))
        self.dying_wish_uses = 0;

    for(;;)
    {
        if(!self player_has_custom_perk("Dying_Wish"))
            break;
        self.dying_wish_on_cooldown = 0;
        if(isDefined(self.perk10back)) self.perk10back.alpha = 1;
        if(isDefined(self.perk10front)) self.perk10front.alpha = 1;
        self waittill("dying_wish_charge");
        if(isDefined(self.perk10back)) self.perk10back.alpha = 0.3;
        if(isDefined(self.perk10front)) self.perk10front.alpha = 0.4;
        self.dying_wish_uses++;
        self.dying_wish_on_cooldown = 1;
        wait 300;
    }
}

ext_rampage_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_rampage_singleton");
    self endon("ext_rampage_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("Rampage"))
            break;
        if(isDefined(self.perk12back)) self.perk12back.alpha = 0.3;
        if(isDefined(self.perk12front)) self.perk12front.alpha = 0.4;
        self.rampage = 0;
        self.rampage_on_cooldown = 1;
        wait 600;
        self.rampage_on_cooldown = 0;
        self waittill("rampage_activation");
        self.rampage = 1;
        self iprintln("^1Rampage Ability Activated");
        if(isDefined(self.perk12back)) self.perk12back.alpha = 1;
        if(isDefined(self.perk12front)) self.perk12front.alpha = 1;
        wait 30;
        self iprintln("^1Rampage Effect Finished");
    }
}

ext_guarding_strike_think()
{
    level endon("end_game");
    self endon("disconnect");
    self endon("stopcustomperk");
    self notify("ext_guarding_strike_singleton");
    self endon("ext_guarding_strike_singleton");

    for(;;)
    {
        if(!self player_has_custom_perk("Guarding_Strike"))
            break;
        if(isDefined(self.perk14back)) self.perk14back.alpha = 0.3;
        if(isDefined(self.perk14front)) self.perk14front.alpha = 0.4;
        self.GS_on = 0;
        self.GS_on_cooldown = 1;
        wait 600;
        self.GS_on_cooldown = 0;
        self waittill("GS_activation");
        self iprintln("^2Guarding Strike Activated!");
        self enableInvulnerability();
        self.GS_on = 1;
        if(isDefined(self.perk14back)) self.perk14back.alpha = 1;
        if(isDefined(self.perk14front)) self.perk14front.alpha = 1;
        wait 15;
        self iprintln("^2Guarding Strike Shield Dissipated!");
        self disableInvulnerability();
    }
}

custom_get_player_weapon_limit(player)
{
    weapon_limit = 2;
    has_mule = false;
    if(player hasPerk("specialty_additionalprimaryweapon"))
        has_mule = true;
    else if(player player_has_custom_perk("MULE"))
        has_mule = true;

    if(has_mule)
    {
        if(isDefined(player.weapon_limit_counter) && player.weapon_limit_counter >= 3)
            weapon_limit = player.weapon_limit_counter;
        else
            weapon_limit = 3;
    }
    else 
    {
        weapons = player getWeaponsListPrimaries();
        if(weapons.size > 2)
            player takeWeapon(weapons[2]);
    }
    return weapon_limit;
}

enforce_mod_compatibility()
{
    level endon("end_game");

    while(true)
    {
        level.get_player_weapon_limit = ::custom_get_player_weapon_limit;
        level.perk_purchase_limit = 99;

        if(isDefined(level.original_damagecallback) && level.original_damagecallback == ::multi_perks_actor_damage_wrapper)
        {
            if(isDefined(level.compat_prev_callbackactordamage) && level.compat_prev_callbackactordamage != ::multi_perks_actor_damage_wrapper)
                level.original_damagecallback = level.compat_prev_callbackactordamage;
        }

        if(isDefined(level.callbackactordamage) && level.callbackactordamage != ::multi_perks_actor_damage_wrapper)
        {
            level.compat_prev_callbackactordamage = level.callbackactordamage;
            level.callbackactordamage = ::multi_perks_actor_damage_wrapper;
        }

        if(!isDefined(level.player_damage_callbacks))
        {
            level.player_damage_callbacks = [];
            level.player_damage_callbacks[0] = ::multi_perks_player_damage_wrapper;
        }
        else
        {
            needs_wrap = false;
            for(i = 0; i < level.player_damage_callbacks.size; i++)
            {
                if(level.player_damage_callbacks[i] != ::multi_perks_player_damage_wrapper)
                {
                    needs_wrap = true;
                    break;
                }
            }
            if(needs_wrap)
            {
                level.compat_prev_player_damage_callbacks = [];
                for(i = 0; i < level.player_damage_callbacks.size; i++)
                {
                    if(level.player_damage_callbacks[i] != ::multi_perks_player_damage_wrapper)
                    {
                        level.compat_prev_player_damage_callbacks[level.compat_prev_player_damage_callbacks.size] = level.player_damage_callbacks[i];
                    }
                }
                level.player_damage_callbacks = [];
                level.player_damage_callbacks[0] = ::multi_perks_player_damage_wrapper;
            }
        }

        if(!isDefined(level._game_module_game_end_check) || level._game_module_game_end_check != ::fighters_fizz_game_end_check)
        {
            level.original_game_module_game_end_check = level._game_module_game_end_check;
            level._game_module_game_end_check = ::fighters_fizz_game_end_check;
        }

        if(!isDefined(level.zbarrier_zombie_tear_notetrack_override) || level.zbarrier_zombie_tear_notetrack_override != ::repairman_tear_chunk_callback)
        {
            level.original_zbarrier_tear_override = level.zbarrier_zombie_tear_notetrack_override;
            level.zbarrier_zombie_tear_notetrack_override = ::repairman_tear_chunk_callback;
        }

        if(!isDefined(level.player_out_of_playable_area_monitor_callback) || level.player_out_of_playable_area_monitor_callback != ::multi_perks_oob_monitor_callback)
        {
            level.original_player_oob_callback = level.player_out_of_playable_area_monitor_callback;
            level.player_out_of_playable_area_monitor_callback = ::multi_perks_oob_monitor_callback;
        }

        wait 0.2;
    }
}

fighters_fizz_game_end_check()
{
    players = get_players();
    foreach(p in players)
    {
        if(p.sessionstate != "spectator")
        {
            if(is_true(p.whos_who_active) || isDefined(p.e_whos_who_corpse))
            {
                return false;
            }
            if(is_true(p.fighters_fizz_active) || is_true(p.tombstone_solo_active))
            {
                return false;
            }
            if((is_true(p.has_fighters_fizz) || (p is_solo_lobby() && is_true(p.has_tombstone))) && p maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(p.whos_who_finishing))
            {
                return false;
            }
        }
    }

    if(isDefined(level.original_game_module_game_end_check) && level.original_game_module_game_end_check != ::fighters_fizz_game_end_check)
    {
        return [[ level.original_game_module_game_end_check ]]();
    }

    return true;
}

multi_perks_actor_damage_wrapper( inflictor, attacker, damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex )
{
    final_damage = damage;

    if(isDefined(attacker) && isPlayer(attacker))
    {
        melee_kind = attacker classify_melee_damage(meansofdeath, weapon);
        is_melee = (melee_kind == "melee");
        is_thrown_ballistic = (melee_kind == "ballistic_blade");

        if(is_melee && is_true(attacker.has_muscle_milk) && attacker hasPerk("specialty_quickrevive") && !attacker.muscle_milk_cooldown && !attacker.is_purchasing)
        {
            attacker thread muscle_milk_attack(self, vpoint);
        }

        if((is_thrown_ballistic || is_melee) && !is_true(attacker.ethereal_razor_in_cleave) && !is_true(level.ethereal_razor_in_cleave))
        {
            er_active = (is_true(attacker.has_ethereal_razor) && isDefined(attacker.ethereal_razor_level) && attacker.ethereal_razor_level > 0);
            ca_active = (is_true(attacker.has_crusaders_ale) && isDefined(attacker.crusaders_level) && attacker.crusaders_level > 0);

            if(er_active)
            {
                er_mult = 6 * attacker.ethereal_razor_level;
                final_damage = int(final_damage * er_mult);

                heal_amount = 50 * attacker.ethereal_razor_level;
                if(attacker.health < attacker.maxhealth)
                {
                    attacker.health = min(attacker.maxhealth, attacker.health + heal_amount);
                }
            }

            if(ca_active)
            {
                ca_dmg_mult = 3 + (2 * (attacker.crusaders_level - 1));
                final_damage = int(final_damage * ca_dmg_mult);

                self.crusaders_last_melee_attacker = attacker;
                self.crusaders_last_melee_time = GetTime();
                self.crusaders_last_melee_weapon = weapon;

                if(final_damage < self.health)
                {
                    ca_pts_mult = 3 * attacker.crusaders_level;
                    pc_mult = (isDefined(attacker.point_multiplier) && attacker.point_multiplier > 1) ? attacker.point_multiplier : 1;
                    zm_mult = attacker maps\mp\zombies\_zm_score::get_points_multiplier(attacker);
                    hit_extra = int(10 * zm_mult * pc_mult * (ca_pts_mult - 1));
                    if(hit_extra > 0)
                    {
                        attacker maps\mp\zombies\_zm_score::add_to_player_score(hit_extra);
                        attacker.pers["score"] = attacker.score;
                    }
                }
            }

            if(er_active && is_melee)
            {
                attacker thread ethereal_razor_cleave(self, vpoint, final_damage, weapon);
            }
        }

        if(is_true(attacker.has_dam_a_nade) && isDefined(attacker.dam_a_nade_level) && attacker.dam_a_nade_level > 0 && !is_true(attacker.exo_slam_active))
        {
            is_grenade = false;
            is_explosive = false;

            if(meansofdeath == "MOD_GRENADE" || meansofdeath == "MOD_GRENADE_SPLASH")
                is_grenade = true;
            else if(meansofdeath == "MOD_EXPLOSIVE" || meansofdeath == "MOD_PROJECTILE" || meansofdeath == "MOD_PROJECTILE_SPLASH")
                is_explosive = true;

            if(isDefined(weapon))
            {
                if(issubstr(weapon, "grenade") || issubstr(weapon, "frag") || issubstr(weapon, "semtex") || issubstr(weapon, "claymore") || issubstr(weapon, "betty"))
                    is_grenade = true;
                else if(issubstr(weapon, "rpg") || issubstr(weapon, "ray") || issubstr(weapon, "war_machine") || issubstr(weapon, "mortar") || issubstr(weapon, "launcher"))
                    is_explosive = true;
            }

            if(is_grenade)
            {
                final_damage = int(final_damage * (10 * attacker.dam_a_nade_level));
            }
            else if(is_explosive)
            {
                final_damage = int(final_damage * (2 * attacker.dam_a_nade_level));
            }
        }

        if(attacker hasPerk("specialty_rof") && isDefined(attacker.punchcola_damage_level) && attacker.punchcola_damage_level > 1)
        {
            final_damage = int(final_damage * attacker.punchcola_damage_level);
        }

        if(isDefined(weapon) && weapon != "none" && !is_true(attacker.ethereal_razor_in_cleave) && !is_true(attacker.vigor_rush_in_explosion))
        {
            pap_lvl = attacker get_weapon_pap_level(weapon);
            if(pap_lvl >= 2)
                final_damage = int(final_damage * pap_lvl);
        }

        if(is_true(attacker.has_vigor_rush) && !is_true(attacker.vigor_rush_in_explosion))
        {
            if(meansofdeath == "MOD_PISTOL_BULLET" || meansofdeath == "MOD_RIFLE_BULLET")
            {
                if(isDefined(vpoint))
                {
                    if(isDefined(vdir) && length(vdir) > 0.01)
                    {
                        hit_normal = -1 * vectornormalize(vdir);
                        impact_pos = vpoint + (hit_normal * 4);
                    }
                    else
                    {
                        hit_normal = (0, 0, 1);
                        impact_pos = vpoint;
                    }
                }
                else
                {
                    impact_pos = self.origin + (0, 0, 40);
                    hit_normal = (0, 0, 1);
                }

                cur_time = GetTime();
                if(!isDefined(attacker.last_vigor_rush_fx_time) || (cur_time - attacker.last_vigor_rush_fx_time >= 15))
                {
                    attacker.last_vigor_rush_fx_time = cur_time;

                    if(isDefined(level._effect["vigor_rush_impact"]))
                        playfx(level._effect["vigor_rush_impact"], impact_pos, hit_normal);
                    else if(isDefined(level._effect["wood_chunk_destory"]))
                        playfx(level._effect["wood_chunk_destory"], impact_pos, hit_normal);
                }

                vr_lvl = (isDefined(attacker.vigor_rush_level) && attacker.vigor_rush_level > 0) ? attacker.vigor_rush_level : 1;
                vr_mult = (vr_lvl <= 1) ? 1 : (2 * (vr_lvl - 1));
                vr_dmg = 150 * vr_mult;

                attacker.vigor_rush_in_explosion = true;
                nearby_zombies = get_round_enemy_array();
                foreach(nz in nearby_zombies)
                {
                    if(isDefined(nz) && isAlive(nz) && nz != self)
                    {
                        if(distance(nz.origin, impact_pos) <= 60)
                        {
                            nz dodamage(vr_dmg, impact_pos, attacker, attacker, "MOD_GRENADE_SPLASH");
                        }
                    }
                }
                attacker.vigor_rush_in_explosion = false;

                final_damage += vr_dmg;
            }
        }

        if(is_true(attacker.fighters_fizz_active) || (attacker maps\mp\zombies\_zm_laststand::player_is_in_laststand() && is_true(attacker.has_fighters_fizz)))
        {
            if(final_damage >= self.health || (isDefined(self.health) && self.health <= 0) || !isAlive(self))
            {
                attacker notify("fighters_fizz_kill");
            }
        }

        if(is_true(attacker.has_guardian_angel) && is_true(attacker.guardian_angel_charging))
        {
            if(final_damage >= self.health || (isDefined(self.health) && self.health <= 0) || !isAlive(self))
            {
                attacker.guardian_angel_kills++;
                if(attacker.guardian_angel_kills >= attacker.guardian_angel_kills_needed)
                {
                    attacker.guardian_angel_charging = false;
                    attacker.guardian_angel_kills = attacker.guardian_angel_kills_needed;
                    attacker iprintln("^2Guardian Angel Ale Fully Charged! Ready to protect!");
                    attacker playsoundtoplayer("zmb_perks_packa_ready", attacker);
                }
            }
        }

        if(is_true(attacker.has_tactiquilla))
        {
            if(final_damage >= self.health || (isDefined(self.health) && self.health <= 0) || !isAlive(self))
            {
                attacker thread tactiquilla_on_zombie_kill();
            }
        }
    }

    old_maxhealth = undefined;
    if(isDefined(attacker) && isPlayer(attacker) && attacker hasPerk("specialty_armorvest") && isDefined(attacker.multi_juggernog_counter) && attacker.multi_juggernog_counter > 1)
    {
        old_maxhealth = attacker.maxhealth;
    }

    if(isDefined(level.compat_prev_callbackactordamage))
    {
        self [[ level.compat_prev_callbackactordamage ]]( inflictor, attacker, final_damage, flags, meansofdeath, weapon, vpoint, vdir, shitloc, psoffsettime, boneindex );
    }

    if(isDefined(old_maxhealth) && isDefined(attacker) && isPlayer(attacker))
    {
        min_jugg_health = 250 + ((attacker.multi_juggernog_counter - 1) * 150);
        max_jugg_cap = 350 + ((attacker.multi_juggernog_counter - 1) * 150);

        if(attacker.maxhealth < min_jugg_health)
        {
            if(attacker.maxhealth == 350 && old_maxhealth >= min_jugg_health)
            {
                attacker.maxhealth = old_maxhealth + 1;
                if(attacker.maxhealth > max_jugg_cap)
                    attacker.maxhealth = max_jugg_cap;
                attacker.health = attacker.maxhealth;
            }
            else
            {
                attacker.maxhealth = min_jugg_health;
                if(attacker.health > attacker.maxhealth)
                    attacker.health = attacker.maxhealth;
            }
        }
    }
}

multi_perks_player_damage_wrapper( einflictor, eattacker, idamage, idflags, smeansofdeath, sweapon, vpoint, vdir, shitloc, psoffsettime, boneindex )
{
    if(is_true(self.is_sliding))
        return 0;

    if(is_true(self.exo_slam_active) || is_true(self.is_slamming) || (isDefined(self.last_slam_time) && (GetTime() - self.last_slam_time < 1500)))
    {
        if(smeansofdeath == "MOD_FALLING")
            return 0;
        if(isDefined(eattacker) && eattacker == self)
            return 0;
    }

    if(is_true(self.has_jetpack) && smeansofdeath == "MOD_FALLING")
    {
        if(self.jump_boost > 0 || (isDefined(self.last_boost_time) && (GetTime() - self.last_boost_time < 2500)))
            return 0;
    }

    if(is_true(self.has_guardian_angel) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.fighters_fizz_active))
    {
        if(is_true(self.guardian_angel_active))
            return 0;

        if(is_true(self.guardian_angel_buffer_active))
            return 0;

        if(is_true(self.guardian_angel_charging))
        {
            if(self.guardian_angel_level >= 2)
            {
                self thread guardian_angel_buffer_activate();
            }
        }
        else
        {
            self thread guardian_angel_activate();
            return 0;
        }
    }

    final_damage = idamage;

    has_custom_save = (isDefined(self.e_whos_who_corpse) || is_true(self.has_whos_who) || self hasPerk("specialty_finalstand") || is_true(self.has_fighters_fizz) || (self is_solo_lobby() && is_true(self.has_tombstone))) && !is_true(self.afterlife) && !is_true(self.keep_perks) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand();
    saved_lives_cb = undefined;
    if(has_custom_save && getdvar("mapname") == "zm_prison")
    {
        saved_lives_cb = self.lives;
        self.lives = 0;
    }

    if(isDefined(level.compat_prev_player_damage_callbacks))
    {
        for(i = 0; i < level.compat_prev_player_damage_callbacks.size; i++)
        {
            res = self [[ level.compat_prev_player_damage_callbacks[i] ]]( einflictor, eattacker, final_damage, idflags, smeansofdeath, sweapon, vpoint, vdir, shitloc, psoffsettime, boneindex );
            if(isDefined(res) && res != -1)
            {
                final_damage = res;
                break;
            }
        }
    }

    if(isDefined(saved_lives_cb) && !is_true(self.afterlife))
    {
        self.lives = saved_lives_cb;
    }

    if(final_damage <= 0)
        return 0;

    if(final_damage >= self.health && isDefined(self.e_whos_who_corpse) && !is_true(self.afterlife) && !is_true(self.keep_perks) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
    {
        corpse = self.e_whos_who_corpse;
        corpse_origin = corpse.origin;
        corpse_angles = corpse.angles;
        if(!maps\mp\zombies\_zm_utility::check_point_in_enabled_zone(corpse_origin, 1, getentarray("player_volume", "script_noteworthy")))
        {
            safe = self get_safe_respawn_point();
            corpse_origin = safe.origin;
            corpse_angles = safe.angles;
        }

        self setorigin(corpse_origin);
        self setplayerangles(corpse_angles);

        self.whos_who_active = false;
        self.whos_who_finishing = true;
        self.e_whos_who_corpse = undefined;
        true_lives = isDefined(self.whos_who_saved_lives) ? self.whos_who_saved_lives : self.lives;
        self.whos_who_saved_lives = undefined;
        self whos_who_remove_perk();
        self.has_whos_who = false;
        self.can_buy_whos_who = true;
        self.fighters_fizz_saved_has_whos_who = false;
        self notify("whos_who_ended");
        self thread whos_who_corpse_cleanup(corpse, false);

        if(is_true(self.has_fighters_fizz) && !is_true(self.fighters_fizz_active))
        {
            cur_primaries = self getweaponslistprimaries();
            if(isDefined(cur_primaries) && cur_primaries.size > 0)
                self.fighters_fizz_saved_weapons = cur_primaries;
            cur_w = self getcurrentweapon();
            if(isDefined(cur_w) && cur_w != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(cur_w))
                self.fighters_fizz_saved_active_weapon = cur_w;

            self fighters_fizz_prepare_lives(true_lives);
            self.fighters_fizz_coop_snapshot = self capture_tombstone_snapshot(true);
            self.fighters_fizz_active = true;
            self allowstand(false);
            self allowcrouch(false);
            self allowprone(true);
            self setstance("prone");
            self setmovespeedscale(0.35);

            self thread maps\mp\zombies\_zm_laststand::playerlaststand(undefined, undefined, 1000, "MOD_SUICIDE", "none", (1,0,0), "none", 0, 0);
            self thread fighters_fizz_active_laststand();
            return 0;
        }
        else if(self is_solo_lobby() && is_true(self.has_tombstone))
        {
            self thread tombstone_solo_finish_after_shadow_down(true_lives, corpse_origin);
            return 0;
        }
        else if(self is_solo_lobby() && ((getdvar("mapname") != "zm_prison" && (self hasPerk("specialty_quickrevive") || (isDefined(true_lives) && true_lives > 0))) || (getdvar("mapname") == "zm_prison" && self hasPerk("specialty_quickrevive"))))
        {
            self.had_quickrevive = false;
            if(self hasPerk("specialty_quickrevive"))
            {
                self unsetperk("specialty_quickrevive");
                self.num_perks--;
                self maps\mp\zombies\_zm_perks::set_perk_clientfield("specialty_quickrevive", 0);
            }
            if(getdvar("mapname") == "zm_prison")
            {
                if(isDefined(self.motd_saved_afterlife_lives))
                {
                    self.lives = self.motd_saved_afterlife_lives;
                    self.motd_saved_afterlife_lives = undefined;
                }
                else if(isDefined(true_lives))
                {
                    self.lives = true_lives;
                }
                self setclientfieldtoplayer("player_lives", self.lives);
            }
            else
            {
                self.lives = max(0, (isDefined(true_lives) ? true_lives : 1) - 1);
            }
            playsoundatposition("evt_ww_appear", corpse_origin);
            playfx(level._effect["chugabud_revive_fx"], corpse_origin);
            self iprintlnbold("^3Killed in Shadow Mode! Solo Quick Revive activated!");
            self playsound("zmb_perks_packa_ready");
            self.health = self.maxhealth;
            self.whos_who_finishing = false;
            self allowstand(true);
            self allowcrouch(true);
            self allowprone(true);
            self setstance("stand");
            if(!isDefined(self.tactiquilla_active_speed_scale))
            {
                expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
                self setmovespeedscale(expected_scale);
            }
            if(isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
            {
                self thread restore_external_custom_perks(self.whos_who_saved_ext_custom_perks);
                self.whos_who_saved_ext_custom_perks = undefined;
            }
            return 0;
        }
        else
        {
            self.whos_who_saved_ext_custom_perks = undefined;
            if(!self is_solo_lobby() && is_true(self.has_tombstone))
                self.tombstone_coop_pending_stash = self capture_tombstone_snapshot(true);
            self.whos_who_finishing = false;
            if(getdvar("mapname") == "zm_prison")
            {
                if(isDefined(self.motd_saved_afterlife_lives))
                {
                    self.lives = self.motd_saved_afterlife_lives;
                    self.motd_saved_afterlife_lives = undefined;
                }
                self.waiting_to_revive = 1;
            }
        }
    }
    if(isDefined(self.has_winters_wail) && self.has_winters_wail && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !isDefined(self.e_whos_who_corpse))
    {
        is_zombie_damage = false;
        if(isDefined(eattacker))
        {
            if(isDefined(eattacker.is_zombie) && eattacker.is_zombie)
                is_zombie_damage = true;
            else if(isDefined(eattacker.team) && eattacker.team == level.zombie_team)
                is_zombie_damage = true;
            else if(isAi(eattacker))
                is_zombie_damage = true;
        }

        if(isDefined(smeansofdeath) && (smeansofdeath == "MOD_FALLING" || smeansofdeath == "MOD_SUICIDE"))
            is_zombie_damage = false;

        if(is_zombie_damage)
        {
            if(isDefined(eattacker) && isDefined(eattacker.is_frozen) && eattacker.is_frozen)
            {
                return 0;
            }

            if(isDefined(self.winters_wail_invulnerable) && self.winters_wail_invulnerable)
            {
                return 0;
            }

            if(self.winters_wail_charges > 0)
            {
                if(self.health <= 150 || final_damage >= self.health)
                {
                    self thread winters_wail_blast();
                    self thread winters_wail_emergency_invulnerability(1.5);
                    return 0;
                }
                else if(self.health < self.maxhealth && !self.winters_wail_lock)
                {
                    self thread winters_wail_blast();
                    self thread winters_wail_emergency_invulnerability(1.0);
                }
            }
        }
    }
    else if(final_damage >= self.health && !is_true(self.afterlife) && !is_true(self.keep_perks) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.whos_who_active))
    {
        if(is_true(self.fighters_fizz_active) || is_true(self.fighters_fizz_running) || is_true(self.tombstone_solo_active))
            return 0;

        if(self is_player_out_of_bounds(smeansofdeath))
        {
            safe = self get_safe_respawn_point();
            self setorigin(safe.origin);
            self setplayerangles(safe.angles);
            if(isDefined(self.bleedout_time) && self.bleedout_time <= 0)
                self.bleedout_time = getDvarFloat("player_lastStandBleedoutTime");
        }

        if(!self is_solo_lobby() && is_true(self.has_tombstone))
        {
            self.tombstone_coop_pending_stash = self capture_tombstone_snapshot(true);
        }

        if((is_true(self.has_whos_who) || self hasPerk("specialty_finalstand")) && !isDefined(self.e_whos_who_corpse) && !is_true(self.whos_who_finishing))
        {
            self.whos_who_active = true;
            self thread whos_who_laststand();
            return 0;
        }

        if(is_true(self.has_fighters_fizz) && !is_true(self.fighters_fizz_active))
        {
            self fighters_fizz_prepare_lives(self.lives);
            self.fighters_fizz_coop_snapshot = self capture_tombstone_snapshot(true);
            self.fighters_fizz_active = true;
            self allowstand(false);
            self allowcrouch(false);
            self allowprone(true);
            self setstance("prone");
            self setmovespeedscale(0.35);

            self thread maps\mp\zombies\_zm_laststand::playerlaststand(einflictor, eattacker, final_damage, smeansofdeath, sweapon, vdir, shitloc, psoffsettime, 0);
            self thread fighters_fizz_active_laststand();
            return 0;
        }
        else if(!is_true(self.has_fighters_fizz) && !is_true(self.fighters_fizz_active) && self is_solo_lobby() && is_true(self.has_tombstone) && !is_true(self.tombstone_solo_active))
        {
            self tombstone_solo_begin_down();
            if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
                self thread maps\mp\zombies\_zm_laststand::playerlaststand(einflictor, eattacker, final_damage, smeansofdeath, sweapon, vdir, shitloc, psoffsettime, 0);
            return 0;
        }
    }

    if(self hasPerk("specialty_armorvest") && isDefined(self.multi_juggernog_counter) && self.multi_juggernog_counter > 1)
    {
        min_jugg_health = 250 + ((self.multi_juggernog_counter - 1) * 150);
        if(self.maxhealth < min_jugg_health)
        {
            self.maxhealth = min_jugg_health;
        }
    }

    return final_damage;
}

monitor_juggernog_health()
{
    self endon("disconnect");
    for(;;)
    {
        if(self hasPerk("specialty_armorvest") && isDefined(self.multi_juggernog_counter) && self.multi_juggernog_counter > 1)
        {
            min_health = 250 + ((self.multi_juggernog_counter - 1) * 150);
            if(self.maxhealth < min_health)
            {
                self.maxhealth = min_health;
            }
        }
        wait 0.1;
    }
}

monitor_staminup_speed()
{
    self endon("disconnect");
    for(;;)
    {
        if(self hasPerk("specialty_longersprint") && isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
        {
            if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.fighters_fizz_active))
            {
                if(!isDefined(self.n_move_scale) || self.n_move_scale >= 1.0)
                {
                    if(!isDefined(self.tactiquilla_active_speed_scale))
                    {
                        expected_scale = 1.0 + (0.10 * self.multi_staminup_counter);
                        self setmovespeedscale(expected_scale);
                    }
                }
            }
        }
        wait 0.5;
    }
}

init_jetpack()
{
    self endon("disconnect");
    level endon("end_game");
    
    self.sprint_boost = 0; self.jump_boost = 0; self.slam_boost = 0;
    self.exo_boost = 100; self.is_flying_jetpack = 0;
    self.last_boost_time = 0; self.boost_cooldown = false; self.hover_active = false;
    self.is_sliding = false;
    self.last_slide_time = 0;
    
    self thread monitor_exo_boost();
    self thread handle_jetpack_movement();
    self thread monitor_exo_slide();
}

handle_jetpack_movement()
{
    self endon("disconnect");
    level endon("end_game");
    
    while(1)
    {
        if(self.has_jetpack && !self isonground() && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.fighters_fizz_active))
        {
            if(self sprintbuttonpressed() || self jumpbuttonpressed()) { wait_network_frame(); continue; }
            
            self.sprint_boost = 0; self.jump_boost = 0; self.slam_boost = 0;
            start_slam_z = self.origin[2];
            
            while(!self isonground())
            {
                if(self.exo_boost >= 20 && self.jump_boost < 1 && self jumpbuttonpressed())
                {
                    self.is_flying_jetpack = 1; self.jump_boost++;
                    earthquake(0.22, 0.9, self.origin, 850);
                    self playrumbleonentity("damage_heavy");
                    self setvelocity((self getvelocity()[0], self getvelocity()[1], 350));
                    self thread land(); self.exo_boost -= 20; self thread monitor_exo_boost();
                }
                
                if(self.exo_boost >= 20 && self.sprint_boost < 1 && self sprintbuttonpressed())
                {
                    self.is_flying_jetpack = 1; self.sprint_boost++;
                    angles = self getplayerangles(); direction = anglestoforward(angles);
                    current_vel = self getvelocity();
                    boost_vel = (current_vel[0] + direction[0] * 600, current_vel[1] + direction[1] * 600, current_vel[2]);
                    earthquake(0.22, 0.9, self.origin, 850);
                    self playrumbleonentity("damage_heavy");
                    self setvelocity(boost_vel);
                    self thread land(); self.exo_boost -= 20; self thread monitor_exo_boost();
                }
                
                if(self adsbuttonpressed() && self.exo_boost > 0)
                {
                    current_vel = self getvelocity();
                    hover_vel = (current_vel[0] * 0.92, current_vel[1] * 0.92, -10);
                    self setvelocity(hover_vel);
                    self.exo_boost = max(0, self.exo_boost - 0.4);
                }
                
                if(self.exo_boost >= 30 && self.slam_boost < 1 && self.jump_boost > 0 && self stancebuttonpressed())
                {
                    self.slam_boost++;
                    self.is_slamming = true;
                    self.exo_slam_active = true;
                    start_slam_z = self.origin[2];
                    current_vel = self getvelocity();
                    self setvelocity((current_vel[0] * 0.3, current_vel[1] * 0.3, -650));
                    self playrumbleonentity("damage_heavy");
                    self thread land(); self.exo_boost -= 30; self thread monitor_exo_boost();
                }
                
                wait_network_frame();
            }
            
            if(self.slam_boost > 0)
            {
                self.last_slam_time = GetTime();
                self.exo_slam_active = true;
                drop_height = max(100, start_slam_z - self.origin[2]);
                slam_radius = clamp(int(120 + (drop_height / 350.0) * 120), 120, 240);
                
                slam_mult = 1.0;
                if(is_true(self.has_dam_a_nade) && isDefined(self.dam_a_nade_level) && self.dam_a_nade_level > 0)
                {
                    slam_mult = 2.0 * self.dam_a_nade_level;
                }

                base_dmg = int((2000 + clamp(drop_height * 4, 0, 2000)) * slam_mult);
                radiusdamage(self.origin, slam_radius, base_dmg, int(500 * slam_mult), self, "MOD_GRENADE_SPLASH");

                crush_zombies = get_round_enemy_array();
                foreach(cz in crush_zombies)
                {
                    if(isDefined(cz) && isAlive(cz) && distance2d(cz.origin, self.origin) <= 48 && abs(cz.origin[2] - self.origin[2]) <= 60)
                    {
                        cz dodamage(cz.health + 5000, self.origin, self, self, "MOD_CRUSH");
                    }
                }

                self playsound("zmb_phdflop_explo");
                earthquake(0.45, 0.6, self.origin, 650);
                self playrumbleonentity("damage_heavy");

                if(isDefined(level._effect["exo_slam_explosion"]))
                    playfx(level._effect["exo_slam_explosion"], self.origin);
                else if(isDefined(level._effect["divetonuke_groundhit"]))
                    playfx(level._effect["divetonuke_groundhit"], self.origin);
                else
                    playfx(loadfx("explosions/fx_default_explosion"), self.origin);

                wait 0.2;
                self.exo_slam_active = false;
                self.is_slamming = false;
            }
        }
        wait_network_frame();
    }
}

monitor_exo_boost()
{
    self endon("disconnect");
    self notify("boostMonitor");
    self endon("boostMonitor");
    
    while(1)
    {
        while(self.exo_boost >= 100) wait_network_frame();
        wait 3;
        while(self.exo_boost < 100) { self.exo_boost = self.exo_boost + 5; wait 0.25; }
    }
}

land()
{
    self endon("disconnect");
    while(!self isonground()) wait_network_frame();
    self.is_flying_jetpack = 0;
}

monitor_exo_slide()
{
    self endon("disconnect");
    self endon("death");
    level endon("end_game");
    self notify("monitor_exo_slide_singleton");
    self endon("monitor_exo_slide_singleton");

    prev_stance = self getstance();

    while(is_true(self.has_jetpack))
    {
        wait 0.05;
        if(!is_true(self.has_jetpack))
            break;

        cur_stance = self getstance();

        if(self isonground() && !is_true(self.is_sliding) && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.fighters_fizz_active))
        {
            vel = self getvelocity();
            speed_2d = length((vel[0], vel[1], 0));
            is_running = (self issprinting() || (self sprintbuttonpressed() && speed_2d > 200));

            stance_pressed = self stancebuttonpressed() || self buttonpressed("BUTTON_B");
            stance_to_crouch = (prev_stance == "stand" && cur_stance == "crouch");

            if(is_running && (stance_pressed || stance_to_crouch) && cur_stance != "prone")
            {
                cur_time = GetTime();
                if(!isDefined(self.last_slide_time) || (cur_time - self.last_slide_time >= 250))
                {
                    self thread do_exo_slide();
                }
            }
        }

        prev_stance = cur_stance;
    }
}

do_exo_slide()
{
    self endon("disconnect");
    self endon("death");
    level endon("end_game");

    self.is_sliding = true;
    self.last_slide_time = GetTime();

    self setstance("crouch");

    angles = self getplayerangles();
    forward_dir = anglestoforward((0, angles[1], 0));
    vel = self getvelocity();
    vel_2d = (vel[0], vel[1], 0);

    if(length(vel_2d) > 80)
        slide_dir = vectornormalize(vel_2d);
    else
        slide_dir = forward_dir;

    self playrumbleonentity("slide_rumble");
    self playsound("zmb_plane_fire_whoosh");
    self playsound("fly_step_run_dirt");

    playfx(loadfx("bio/player/fx_footstep_dust"), self.origin);

    steps = 20;
    speed_scale = 1.0;
    if(isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 0)
        speed_scale = 1.0 + (0.10 * self.multi_staminup_counter);

    initial_speed = 570 * speed_scale;
    final_speed = 220 * speed_scale;

    for(i = 0; i < steps; i++)
    {
        if(!self isonground() || !is_true(self.has_jetpack) || self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
            break;

        if(self getstance() == "prone")
            break;

        if(i > 1 && self jumpbuttonpressed())
        {
            self setstance("stand");
            cur_v = self getvelocity();
            self setvelocity((cur_v[0], cur_v[1], 260));
            break;
        }

        if(i > 1 && (self sprintbuttonpressed() || self issprinting()))
        {
            self setstance("stand");
            break;
        }

        if(self getstance() == "stand")
            self setstance("crouch");

        frac = i / (steps * 1.0);
        cur_speed = initial_speed - (initial_speed - final_speed) * frac;

        cur_z = self getvelocity()[2];
        self setvelocity((slide_dir[0] * cur_speed, slide_dir[1] * cur_speed, cur_z));

        if(i % 3 == 0)
        {
            zombies = get_round_enemy_array();
            hit_zombie = false;
            foreach(z in zombies)
            {
                if(isDefined(z) && isAlive(z) && distance2d(self.origin, z.origin) <= 45 && abs(self.origin[2] - z.origin[2]) <= 40)
                {
                    z dodamage(100, self.origin, self, self, "MOD_IMPACT");
                    hit_zombie = true;
                }
            }

            if(hit_zombie && (!isDefined(self.last_slide_explo_time) || (GetTime() - self.last_slide_explo_time >= 5000)))
            {
                self.last_slide_explo_time = GetTime();
                self playsound("zmb_phdflop_explo");
                earthquake(0.45, 0.6, self.origin, 650);
                self playrumbleonentity("damage_heavy");

                if(isDefined(level._effect["exo_slam_explosion"]))
                    playfx(level._effect["exo_slam_explosion"], self.origin);
                else if(isDefined(level._effect["divetonuke_groundhit"]))
                    playfx(level._effect["divetonuke_groundhit"], self.origin);
                else
                    playfx(loadfx("explosions/fx_default_explosion"), self.origin);

                nearby_zombies = get_round_enemy_array();
                foreach(nz in nearby_zombies)
                {
                    if(isDefined(nz) && isAlive(nz) && distance(nz.origin, self.origin) <= 220)
                    {
                        nz dodamage(nz.health + 5000, self.origin, self, self, "MOD_GRENADE_SPLASH");
                    }
                }
            }
        }

        wait 0.05;
    }

    self.is_sliding = false;
}

point_crusher_multiplier(player, zombie_team, player_points)
{
    if(isDefined(player.multi_pointcrusher_counter) && player.multi_pointcrusher_counter > 0)
    {
        player_points *= player.multi_pointcrusher_counter;
        player maps\mp\zombies\_zm_score::add_to_player_score(player_points);
        player.pers["score"] = player.score;
    }
}

monitor_muscle_milk()
{
    self endon("disconnect");
    self endon("death");
    self endon("muscle_milk_restart");

    while(self.has_muscle_milk)
    {
        if(is_true(self.keep_perks) || isDefined(self.e_whos_who_corpse))
        {
            wait 0.2;
            continue;
        }

        if(!self hasPerk("specialty_quickrevive"))
        {
            self.has_muscle_milk = false;
            break;
        }
        wait 0.1;
    }
}

preload_poltergeist_fx_watcher()
{
    while(true)
    {
        level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );
        wait 1.0;
    }
}

muscle_milk_attack(zombie, hit_origin)
{
    self.muscle_milk_cooldown = true;
    self thread muscle_milk_cooldown_timer();

    center = self.origin;
    if(isDefined(hit_origin))
        center = hit_origin;
    else if(isDefined(zombie) && isDefined(zombie.origin))
        center = zombie.origin;

    level._effect["poltergeist"] = loadfx( "misc/fx_zombie_couch_effect" );

    if(isDefined(level._effect["poltergeist"]))
    {
        playfx(level._effect["poltergeist"], center);
    }
    self playsound("zmb_turbine_explo");

    zombies = getAiArray(level.zombie_team);
    foreach(z in zombies)
    {
        if(isDefined(z) && isAlive(z) && distance(center, z.origin) < 150)
            z doDamage(z.health + 777, z.origin, self);
    }
}

muscle_milk_cooldown_timer()
{
    self endon("disconnect");
    self endon("death");
    self endon("muscle_milk_restart");

    wait 15;
    if(is_true(self.has_muscle_milk))
        self iprintln("^2Muscle Milk Ready!");
    self.muscle_milk_cooldown = false;
}

custom_zombie_damage_multiplier(mod, hit_location, hit_origin, player, amount)
{
    if (isdefined(player) && isplayer(player) && (is_true(player.fighters_fizz_active) || (player maps\mp\zombies\_zm_laststand::player_is_in_laststand() && is_true(player.has_fighters_fizz))))
    {
        if (amount >= self.health || !isAlive(self))
        {
            player notify("fighters_fizz_kill");
        }
    }
    return false;
}

ethereal_razor_cleave(primary_zombie, hit_origin, cleave_damage, melee_weapon)
{
    self endon("disconnect");

    if(!isDefined(melee_weapon))
        melee_weapon = "knife_zm";

    center = self.origin;
    if(isDefined(primary_zombie) && isAlive(primary_zombie))
        center = primary_zombie.origin;
    else if(isDefined(hit_origin) && distanceSquared(self.origin, hit_origin) < 250000)
        center = hit_origin;

    cleave_radius = 80;
    cleave_radius_sq = cleave_radius * cleave_radius;
    zombies = getAiArray(level.zombie_team);
    if(!isDefined(zombies))
        return;

    self.ethereal_razor_in_cleave = true;
    level.ethereal_razor_in_cleave = true;
    for(i = 0; i < zombies.size; i++)
    {
        z = zombies[i];
        if(!isDefined(z) || !isAlive(z))
            continue;
        if(isDefined(primary_zombie) && z == primary_zombie)
            continue;
        if(isDefined(z.is_inert) && z.is_inert)
            continue;

        if(distancesquared(center, z.origin) <= cleave_radius_sq)
        {
            z dodamage(cleave_damage, z.origin, self, self, "none", "MOD_MELEE", 0, melee_weapon);
        }
    }
    self.ethereal_razor_in_cleave = false;
    level.ethereal_razor_in_cleave = false;
}

dam_a_nade_round_watcher()
{
    self endon("disconnect");
    for(;;)
    {
        level waittill("end_of_round");
        if(is_true(self.has_dam_a_nade))
        {
            lethal = self maps\mp\zombies\_zm_utility::get_player_lethal_grenade();
            if(isDefined(lethal) && lethal != "" && self hasweapon(lethal))
            {
                self setweaponammoclip(lethal, 5);
            }
            tactical = self maps\mp\zombies\_zm_utility::get_player_tactical_grenade();
            if(isDefined(tactical) && tactical != "" && self hasweapon(tactical))
            {
                cur_tactical = self getweaponammoclip(tactical);
                if(cur_tactical < 4)
                    self setweaponammoclip(tactical, cur_tactical + 1);
            }
        }
    }
}

monitor_player_weapons()
{
    self endon("disconnect");
    for(;;)
    {
        if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.is_purchasing) && !is_true(self.afterlife) && !isDefined(self.e_whos_who_corpse) && !is_true(self.fighters_fizz_active) && !is_true(self.fighters_fizz_running) && !is_true(self.fighters_fizz_restoring) && !is_true(self.whos_who_active) && !is_true(self.whos_who_finishing) && !is_true(self.tombstone_solo_active))
        {
            cur_weap = self getcurrentweapon();
            if(isDefined(cur_weap) && cur_weap != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(cur_weap))
            {
                self.fighters_fizz_saved_active_weapon = cur_weap;
                if(!self bandolier_skip_weapon(cur_weap))
                    self bandolier_get_vanilla_stock(cur_weap);
            }
            primaries = self getweaponslistprimaries();
            if(isDefined(primaries) && primaries.size > 0)
            {
                self.fighters_fizz_saved_weapons = primaries;
            }

            cur_ext = self capture_external_custom_perks();
            self.saved_ext_custom_perks = cur_ext;

            if(is_true(self.has_fighters_fizz))
            {
                self.fighters_fizz_saved_perks = [];
                perk_list = array("specialty_armorvest", "specialty_fastreload", "specialty_longersprint", "specialty_rof", "specialty_quickrevive", "specialty_additionalprimaryweapon", "specialty_deadshot", "specialty_flakjacket", "specialty_scavenger", "specialty_grenadepullback");
                foreach(p in perk_list)
                {
                    if(self hasPerk(p))
                        self.fighters_fizz_saved_perks[self.fighters_fizz_saved_perks.size] = p;
                }
                self.fighters_fizz_saved_perks = self append_custom_zm_perks(self.fighters_fizz_saved_perks);
                self.fighters_fizz_saved_ext_custom_perks = cur_ext;
                self.fighters_fizz_saved_multi_jugg = self.multi_juggernog_counter;
                self.fighters_fizz_saved_multi_speedcola = self.multi_speedcola_counter;
                self.fighters_fizz_saved_multi_staminup = self.multi_staminup_counter;
                self.fighters_fizz_saved_multi_mule = self.multi_mule_kick_counter;
                self.fighters_fizz_saved_weapon_limit = self.weapon_limit_counter;
                self.fighters_fizz_saved_punchcola_lvl = self.punchcola_damage_level;
                self.fighters_fizz_saved_doubletap1_lvl = self.doubletap_1_level;
                self.fighters_fizz_saved_has_winters = self.has_winters_wail;
                self.fighters_fizz_saved_has_muscle = self.has_muscle_milk;
                self.fighters_fizz_saved_has_vulture = self.has_vulture;
                self.fighters_fizz_saved_has_jetpack = self.has_jetpack;
                self.fighters_fizz_saved_has_cashback = self.has_cashback;
                self.fighters_fizz_saved_cashback_lvl = self.cashback_level;
                self.fighters_fizz_saved_has_repairman = self.has_repairman;
                self.fighters_fizz_saved_repairman_lvl = self.repairman_level;
                self.fighters_fizz_saved_has_ethereal = self.has_ethereal_razor;
                self.fighters_fizz_saved_ethereal_lvl = self.ethereal_razor_level;
                self.fighters_fizz_saved_has_dam_a_nade = self.has_dam_a_nade;
                self.fighters_fizz_saved_dam_a_nade_lvl = self.dam_a_nade_level;
                self.fighters_fizz_saved_has_whos_who = self.has_whos_who;
                self.fighters_fizz_saved_multi_pointcrusher = self.multi_pointcrusher_counter;
                self.fighters_fizz_saved_point_multiplier = self.point_multiplier;
                self.fighters_fizz_saved_pointcrusher_price = self.pointcrusher_price;
                self.fighters_fizz_saved_has_bandolier = self.has_bandolier_bandit;
                self.fighters_fizz_saved_bandolier_lvl = self.bandolier_bandit_level;
                self.fighters_fizz_saved_bandolier_price = self.bandolier_bandit_price;
                self.fighters_fizz_saved_bandolier_stash = self.bandolier_stash;
                self.fighters_fizz_saved_has_blood_bullets = self.has_blood_bullets;
                self.fighters_fizz_saved_has_nitrogen = self.has_nitrogen_cooled;
                self.fighters_fizz_saved_vulture_lvl = isDefined(self.vulture_level) ? self.vulture_level : (is_true(self.has_vulture) ? 1 : 0);
                self.fighters_fizz_saved_has_vigor_rush = self.has_vigor_rush;
                self.fighters_fizz_saved_vigor_lvl = isDefined(self.vigor_rush_level) ? self.vigor_rush_level : (is_true(self.has_vigor_rush) ? 1 : 0);
                self.fighters_fizz_saved_has_crusaders = self.has_crusaders_ale;
                self.fighters_fizz_saved_crusaders_lvl = isDefined(self.crusaders_level) ? self.crusaders_level : (is_true(self.has_crusaders_ale) ? 1 : 0);
                self.fighters_fizz_saved_has_tombstone = self.has_tombstone;
                self.fighters_fizz_saved_has_no_bear = self.has_no_bear_brew;
                self.fighters_fizz_saved_has_no_bear_upg = self.has_no_bear_brew_upgrade;
                self.fighters_fizz_saved_pack_a_box_lvl = self.pack_a_box_level;
                self.fighters_fizz_saved_has_timeslip = self.has_timeslip;
                self.fighters_fizz_saved_timeslip_lvl = self.timeslip_level;
                self.fighters_fizz_saved_has_guardian = self.has_guardian_angel;
                self.fighters_fizz_saved_guardian_lvl = self.guardian_angel_level;
                self.fighters_fizz_saved_has_tactiquilla = self.has_tactiquilla;
                self.fighters_fizz_saved_tactiquilla_lvl = self.tactiquilla_level;
            }

            if(is_true(self.has_tombstone) && !is_true(self.tombstone_solo_active))
            {
                self.pre_down_tombstone_snapshot = self capture_tombstone_snapshot(true);
            }
        }
        wait 0.25;
    }
}

fighters_fizz_watcher()
{
    self endon("disconnect");
    for(;;)
    {
        self waittill("player_downed");

        if(is_true(self.has_whos_who) || is_true(self.whos_who_active) || isDefined(self.e_whos_who_corpse) || is_true(self.whos_who_finishing))
        {
            if(is_true(self.has_whos_who) && !is_true(self.whos_who_active) && !isDefined(self.e_whos_who_corpse) && !is_true(self.whos_who_finishing))
            {
                self.whos_who_active = true;
                self thread whos_who_laststand();
            }
            continue;
        }

        if(!is_true(self.has_fighters_fizz) && !is_true(self.fighters_fizz_active))
            continue;

        if(is_true(self.fighters_fizz_running))
            continue;

        if(self is_player_out_of_bounds(undefined))
        {
            safe = self get_safe_respawn_point();
            self setorigin(safe.origin);
            self setplayerangles(safe.angles);
        }

        if(!is_true(self.fighters_fizz_active))
        {
            self.fighters_fizz_active = true;
            self fighters_fizz_prepare_lives(self.lives);
        }
        if(!isDefined(self.fighters_fizz_coop_snapshot))
            self.fighters_fizz_coop_snapshot = self capture_tombstone_snapshot(true);
        self thread fighters_fizz_active_laststand();
    }
}

fighters_fizz_active_laststand()
{
    self endon("disconnect");
    self endon("death");

    if(is_true(self.fighters_fizz_running))
        return;
    self.fighters_fizz_running = true;

    level.no_end_game_check = 1;

    if(self is_player_out_of_bounds(undefined))
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
    }
    self.bleedout_time = 30.0;

    self allowstand(false);
    self allowcrouch(false);
    self allowprone(true);
    self setstance("prone");
    self setmovespeedscale(0.35);
    self thread fighters_fizz_stance_maintainer();

    wait 0.1;

    self enableweaponcycling();

    if(isDefined(self.fighters_fizz_saved_weapons) && self.fighters_fizz_saved_weapons.size > 0)
    {
        foreach(w in self.fighters_fizz_saved_weapons)
        {
            if(!self hasweapon(w))
            {
                self giveweapon(w);
            }
            clip = self getweaponammoclip(w);
            stock = self getweaponammostock(w);
            if(clip == 0 && stock == 0)
            {
                self setweaponammoclip(w, weaponclipsize(w));
            }
        }
    }

    if(isDefined(self.fighters_fizz_saved_active_weapon) && self hasweapon(self.fighters_fizz_saved_active_weapon))
    {
        self switchtoweaponimmediate(self.fighters_fizz_saved_active_weapon);
    }
    else if(isDefined(self.fighters_fizz_saved_weapons) && self.fighters_fizz_saved_weapons.size > 0)
    {
        self switchtoweaponimmediate(self.fighters_fizz_saved_weapons[0]);
    }

    wait 0.05;
    self enableweaponcycling();
    if(isDefined(self.fighters_fizz_saved_active_weapon) && self hasweapon(self.fighters_fizz_saved_active_weapon))
    {
        self switchtoweaponimmediate(self.fighters_fizz_saved_active_weapon);
    }

    self iprintlnbold("^3[FIGHTER'S FIZZ ACTIVATED!]^7");
    self iprintlnbold("^2Kill a zombie to self-revive!");

    self thread fighters_fizz_downed_hud();
    self thread fighters_fizz_bleedout_timer();

    outcome = self waittill_any_return("fighters_fizz_kill", "fighters_fizz_bleedout", "player_revived");
    self notify("fighters_fizz_ended");
    level.no_end_game_check = undefined;
    self.whos_who_finishing = false;
    self.e_whos_who_corpse = undefined;
    self.fighters_fizz_running = undefined;

    if(outcome == "fighters_fizz_kill")
    {
        self.fighters_fizz_restoring = true;
        self.fighters_fizz_active = false;
        self.has_fighters_fizz = false;

        had_qr = is_true(self.fighters_fizz_had_quickrevive);
        saved_lives = self.fighters_fizz_saved_lives;
        self.fighters_fizz_had_quickrevive = false;

        if(isDefined(saved_lives))
        {
            self.lives = saved_lives;
        }
        else if(flag("solo_game") && had_qr && (!isDefined(self.lives) || self.lives <= 0))
        {
            self.lives = 1;
        }

        if(isDefined(self.motd_saved_afterlife_lives))
        {
            self.lives = self.motd_saved_afterlife_lives;
            self.motd_saved_afterlife_lives = undefined;
        }

        self iprintlnbold("^2Fighter's Fizz Activated! Self-Revived!");
        self playsound("zmb_perks_packa_ready");

        self allowstand(true);
        self allowcrouch(true);
        self allowprone(true);
        self setstance("stand");
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);

        self maps\mp\zombies\_zm_laststand::auto_revive(self);
        self thread fighters_fizz_restore_perks(had_qr, saved_lives);
    }
    else if(outcome == "fighters_fizz_bleedout")
    {
        self.fighters_fizz_active = false;
        self.has_fighters_fizz = false;
        self.can_buy_fighters_fizz = true;
        had_qr = is_true(self.fighters_fizz_had_quickrevive);
        saved_lives = self.fighters_fizz_saved_lives;

        if(self is_player_out_of_bounds(undefined))
        {
            safe = self get_safe_respawn_point();
            self setorigin(safe.origin);
            self setplayerangles(safe.angles);
        }

        if(self is_solo_lobby() && is_true(self.has_tombstone))
        {
            self.fighters_fizz_had_quickrevive = false;
            self.fighters_fizz_saved_lives = undefined;
            self thread tombstone_solo_revive_from_bleedout(had_qr, saved_lives);
            return;
        }
        else if(getdvar("mapname") == "zm_prison" && isDefined(self.motd_saved_afterlife_lives) && self.motd_saved_afterlife_lives > 0)
        {
            self.fighters_fizz_had_quickrevive = false;
            self.fighters_fizz_saved_lives = undefined;
            self.lives = self.motd_saved_afterlife_lives;
            self.motd_saved_afterlife_lives = undefined;
            self.waiting_to_revive = 1;
            flag_clear("wait_and_revive");

            self allowstand(true);
            self allowcrouch(true);
            self allowprone(true);
            self setstance("stand");
            self setmovespeedscale(1.0);

            self maps\mp\zombies\_zm_laststand::auto_revive(self);
            wait 0.05;

            if(isDefined(level.compat_prev_player_damage_callbacks))
            {
                for(i = 0; i < level.compat_prev_player_damage_callbacks.size; i++)
                {
                    self [[ level.compat_prev_player_damage_callbacks[i] ]]( self, self, 1000, 0, "MOD_SUICIDE", "none", self.origin, (0, 0, 1), "none", 0, 0 );
                }
            }
            return;
        }
        else if(self is_solo_lobby() && getdvar("mapname") != "zm_prison" && (had_qr || (isDefined(saved_lives) && saved_lives > 0)))
        {
            self.fighters_fizz_had_quickrevive = false;
            self.fighters_fizz_saved_lives = undefined;
            self iprintlnbold("^3Quick Revive Activated! (Last Resort)");
            if(isDefined(saved_lives))
                self.lives = max(0, saved_lives - 1);
            if(isDefined(self.motd_saved_afterlife_lives))
                self.motd_saved_afterlife_lives = undefined;

            self allowstand(true);
            self allowcrouch(true);
            self allowprone(true);
            self setstance("stand");
            if(!isDefined(self.tactiquilla_active_speed_scale))
            {
                expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
                self setmovespeedscale(expected_scale);
            }

            self maps\mp\zombies\_zm_laststand::auto_revive(self);
        }
        else
        {
            self.fighters_fizz_had_quickrevive = false;
            self.fighters_fizz_saved_lives = undefined;

            if(!self is_solo_lobby() && is_true(self.has_tombstone) && isDefined(self.fighters_fizz_coop_snapshot))
            {
                self.tombstone_coop_pending_stash = self.fighters_fizz_coop_snapshot;
            }

            players = get_players();
            any_alive = false;
            foreach(p in players)
            {
                if(p != self && isAlive(p) && !p maps\mp\zombies\_zm_laststand::player_is_in_laststand() && p.sessionstate != "spectator")
                    any_alive = true;
            }

            if(!any_alive)
            {
                level notify("pre_end_game");
                wait_network_frame();
                level notify("end_game");
            }
            else
            {
                self maps\mp\zombies\_zm_laststand::bleed_out();
            }
        }
    }
    else
    {
        self.fighters_fizz_restoring = true;
        self.fighters_fizz_active = false;
        had_qr = is_true(self.fighters_fizz_had_quickrevive);
        saved_lives = self.fighters_fizz_saved_lives;
        self.fighters_fizz_had_quickrevive = false;
        if(isDefined(self.motd_saved_afterlife_lives))
        {
            self.lives = self.motd_saved_afterlife_lives;
            self.motd_saved_afterlife_lives = undefined;
        }
        self allowstand(true);
        self allowcrouch(true);
        self allowprone(true);
        self setstance("stand");
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);

        self thread fighters_fizz_restore_perks(had_qr, saved_lives);
    }
}

fighters_fizz_stance_maintainer()
{
    self endon("disconnect");
    self endon("death");
    self endon("fighters_fizz_ended");

    while(is_true(self.fighters_fizz_active))
    {
        self allowstand(false);
        self allowcrouch(false);
        self allowprone(true);
        if(self getstance() != "prone")
        {
            self setstance("prone");
        }
        self setmovespeedscale(0.35);
        wait 0.1;
    }
}

fighters_fizz_bleedout_timer()
{
    self endon("disconnect");
    self endon("death");
    self endon("fighters_fizz_ended");

    self thread fighters_fizz_listen_game_bleedout();

    bleedout_time = 30.0;

    wait max(1.0, bleedout_time - 0.5);
    self notify("fighters_fizz_bleedout");
}

fighters_fizz_listen_game_bleedout()
{
    self endon("disconnect");
    self endon("death");
    self endon("fighters_fizz_ended");
    self waittill("bled_out");
    self notify("fighters_fizz_bleedout");
}

fighters_fizz_downed_hud()
{
    self endon("disconnect");
    self endon("death");
    self endon("fighters_fizz_ended");

    bleedout_time = 30.0;

    time_left = int(bleedout_time);

    hud_title = newclienthudelem(self);
    hud_title.alignx = "center";
    hud_title.aligny = "middle";
    hud_title.horzalign = "center";
    hud_title.vertalign = "middle";
    hud_title.font = "default";
    hud_title.y = 120;
    hud_title.foreground = true;
    hud_title.fontscale = 1.4;
    hud_title.alpha = 1;
    hud_title.color = (1, 0.85, 0.2);

    self thread fighters_fizz_hud_cleanup(hud_title);

    while(is_true(self.fighters_fizz_active) && time_left > 0)
    {
        hud_title settext("^3[FIGHTER'S FIZZ ACTIVE]^7 Kill to revive! Time: ^1" + time_left + "^7s");

        wait 1.0;
        time_left--;
    }

    if(isDefined(hud_title))
        hud_title destroy();
}

fighters_fizz_hud_cleanup(hud_title)
{
    self waittill_any("disconnect", "death", "fighters_fizz_ended");
    if(isDefined(hud_title))
        hud_title destroy();
}

fighters_fizz_zombie_death()
{
    if(isDefined(self.attacker) && isPlayer(self.attacker) && (is_true(self.attacker.fighters_fizz_active) || (self.attacker maps\mp\zombies\_zm_laststand::player_is_in_laststand() && is_true(self.attacker.has_fighters_fizz))))
    {
        self.attacker notify("fighters_fizz_kill");
    }
}

fighters_fizz_restore_perks(had_qr, saved_lives)
{
    self endon("disconnect");

    self.fighters_fizz_restoring = true;

    if(!isDefined(had_qr))
        had_qr = is_true(self.fighters_fizz_had_quickrevive);
    if(!isDefined(saved_lives))
        saved_lives = self.fighters_fizz_saved_lives;

    if(!is_true(had_qr))
    {
        if(is_true(self.had_quickrevive) || is_true(self.fighters_fizz_saved_has_muscle) || is_true(self.fighters_fizz_saved_has_repairman) || is_true(self.fighters_fizz_saved_has_no_bear) || (isDefined(self.fighters_fizz_saved_pack_a_box_lvl) && self.fighters_fizz_saved_pack_a_box_lvl > 0))
            had_qr = true;
        else if(isDefined(self.fighters_fizz_saved_perks))
        {
            foreach(sp in self.fighters_fizz_saved_perks)
            {
                if(sp == "specialty_quickrevive")
                {
                    had_qr = true;
                    break;
                }
            }
        }
    }

    self.fighters_fizz_had_quickrevive = false;

    while(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        wait 0.1;
    wait 0.2;

    self allowstand(true);
    self allowcrouch(true);
    self allowprone(true);
    self setstance("stand");
    expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
    self setmovespeedscale(expected_scale);

    // Preserve solo Quick Revive machine uses across Fighter's Fizz restore
    if(is_true(had_qr))
    {
        saved_solo_lives = level.solo_lives_given;
        self.had_quickrevive = true;
        if(!self hasPerk("specialty_quickrevive"))
        {
            level.solo_game_free_player_quickrevive = 1;
            self maps\mp\zombies\_zm_perks::give_perk("specialty_quickrevive");
            if(isDefined(saved_solo_lives))
                level.solo_lives_given = saved_solo_lives;
            if(isDefined(level.solo_lives_given) && level.solo_lives_given < 3 && flag_exists("solo_revive") && flag("solo_revive"))
                flag_clear("solo_revive");
        }
    }

    if(isDefined(self.fighters_fizz_saved_perks))
    {
        foreach(perk in self.fighters_fizz_saved_perks)
        {
            if(perk == "specialty_quickrevive")
                continue;
            if(!self hasPerk(perk))
            {
                self maps\mp\zombies\_zm_perks::give_perk(perk);
            }
        }
    }

    if(self is_solo_lobby())
    {
        if(isDefined(saved_lives) && saved_lives > 0)
            self.lives = saved_lives;
        else if(isDefined(self.fighters_fizz_saved_lives) && self.fighters_fizz_saved_lives > 0)
            self.lives = self.fighters_fizz_saved_lives;
        else
            self.lives = 1;
    }
    saved_ext_custom = (isDefined(self.fighters_fizz_coop_snapshot) && isDefined(self.fighters_fizz_coop_snapshot.ext_custom_perks) && self.fighters_fizz_coop_snapshot.ext_custom_perks.size > 0) ? self.fighters_fizz_coop_snapshot.ext_custom_perks : self.fighters_fizz_saved_ext_custom_perks;
    if((!isDefined(saved_ext_custom) || saved_ext_custom.size == 0) && isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
        saved_ext_custom = self.whos_who_saved_ext_custom_perks;
    self.fighters_fizz_saved_ext_custom_perks = undefined;
    self.whos_who_saved_ext_custom_perks = undefined;
    self.fighters_fizz_saved_lives = undefined;
    self.fighters_fizz_coop_snapshot = undefined;

    if(getdvar("mapname") == "zm_prison")
    {
        if(isDefined(self.motd_saved_afterlife_lives))
        {
            self.lives = self.motd_saved_afterlife_lives;
            self.motd_saved_afterlife_lives = undefined;
        }
        if(isDefined(self.lives))
            self setclientfieldtoplayer("player_lives", self.lives);
    }

    if(isDefined(self.fighters_fizz_saved_multi_jugg) && self.fighters_fizz_saved_multi_jugg > 1)
    {
        self.multi_juggernog_counter = self.fighters_fizz_saved_multi_jugg;
        self.jugger_price = self.starting_jugger_price * self.multi_juggernog_counter;
        self.maxhealth = 250 + ((self.multi_juggernog_counter - 1) * 150);
        self.health = self.maxhealth;
    }

    if(isDefined(self.fighters_fizz_saved_multi_speedcola))
        self.multi_speedcola_counter = self.fighters_fizz_saved_multi_speedcola;

    if(isDefined(self.fighters_fizz_saved_multi_staminup))
        self.multi_staminup_counter = self.fighters_fizz_saved_multi_staminup;

    if(isDefined(self.fighters_fizz_saved_multi_mule))
    {
        self.multi_mule_kick_counter = self.fighters_fizz_saved_multi_mule;
        self.mule_kick_price = self.starting_mule_kick_price * self.multi_mule_kick_counter;
    }

    if(isDefined(self.fighters_fizz_saved_weapon_limit))
        self.weapon_limit_counter = self.fighters_fizz_saved_weapon_limit;

    if(isDefined(self.fighters_fizz_saved_punchcola_lvl))
    {
        self.punchcola_damage_level = self.fighters_fizz_saved_punchcola_lvl;
        self.multi_punchcola_counter = self.punchcola_damage_level;
        self.punchcola_price = self.starting_punchcola_price * self.multi_punchcola_counter;
    }

    if(isDefined(self.fighters_fizz_saved_doubletap1_lvl))
        self.doubletap_1_level = self.fighters_fizz_saved_doubletap1_lvl;

    if(is_true(self.fighters_fizz_saved_has_winters))
    {
        self.has_winters_wail = true;
        self.winters_wail_charges = 3;
    }

    if(is_true(self.fighters_fizz_saved_has_muscle))
    {
        self.has_muscle_milk = true;
        self.muscle_milk_cooldown = false;
        self notify("muscle_milk_restart");
        self thread monitor_muscle_milk();
    }

    if(is_true(self.fighters_fizz_saved_has_vulture))
    {
        self.has_vulture = true;
        self.vulture_level = (isDefined(self.fighters_fizz_saved_vulture_lvl) && self.fighters_fizz_saved_vulture_lvl > 0) ? self.fighters_fizz_saved_vulture_lvl : 1;
        self.vulture_price = 3000 * self.vulture_level;
        self.can_buy_vulture = true;
    }

    if(is_true(self.fighters_fizz_saved_has_jetpack))
    {
        self.has_jetpack = true;
        self thread init_jetpack();
    }

    if(is_true(self.fighters_fizz_saved_has_cashback))
    {
        self.has_cashback = true;
        self.cashback_level = self.fighters_fizz_saved_cashback_lvl;
        self.cashback_price = (self.cashback_level >= 1) ? 2000 : 3000;
        self.can_buy_cashback = (self.cashback_level < 4);
    }

    if(is_true(self.fighters_fizz_saved_has_tombstone))
    {
        self.has_tombstone = true;
        self.can_buy_tombstone = false;
    }

    if(is_true(self.fighters_fizz_saved_has_tactiquilla))
    {
        self.has_tactiquilla = true;
        self.tactiquilla_level = self.fighters_fizz_saved_tactiquilla_lvl;
        self thread tactiquilla_sprint_fire_think();
        self thread tactiquilla_ammo_refund_think();
    }

    if(is_true(self.fighters_fizz_saved_has_repairman))
    {
        self.has_repairman = true;
        self.repairman_level = self.fighters_fizz_saved_repairman_lvl;
        self.repairman_price = 2000 * (self.repairman_level + 1);
    }

    if(is_true(self.fighters_fizz_saved_has_ethereal))
    {
        self.has_ethereal_razor = true;
        self.ethereal_razor_level = self.fighters_fizz_saved_ethereal_lvl;
        self.ethereal_razor_price = 3000 * (self.ethereal_razor_level + 1);
    }

    if(is_true(self.fighters_fizz_saved_has_dam_a_nade))
    {
        self.has_dam_a_nade = true;
        self.dam_a_nade_level = self.fighters_fizz_saved_dam_a_nade_lvl;
        self.dam_a_nade_price = 2500 * (self.dam_a_nade_level + 1);
    }

    // Who's Who is spent on down, never restored by Fighter's Fizz so it can be bought again
    self.has_whos_who = false;
    self.can_buy_whos_who = true;

    if(isDefined(self.fighters_fizz_saved_multi_pointcrusher) && self.fighters_fizz_saved_multi_pointcrusher > 0)
    {
        self.multi_pointcrusher_counter = self.fighters_fizz_saved_multi_pointcrusher;
        self.point_multiplier = self.fighters_fizz_saved_point_multiplier;
        if(isDefined(self.fighters_fizz_saved_pointcrusher_price))
            self.pointcrusher_price = self.fighters_fizz_saved_pointcrusher_price;
    }

    if(is_true(self.fighters_fizz_saved_has_bandolier))
    {
        self.has_bandolier_bandit = true;
        self.bandolier_bandit_level = self.fighters_fizz_saved_bandolier_lvl;
        self.bandolier_bandit_price = self.fighters_fizz_saved_bandolier_price;
        if(isDefined(self.fighters_fizz_saved_bandolier_stash))
            self.bandolier_stash = self.fighters_fizz_saved_bandolier_stash;
        self thread bandolier_bandit_think();
    }

    if(is_true(self.fighters_fizz_saved_has_blood_bullets))
    {
        self.has_blood_bullets = true;
        self thread blood_bullets_think();
    }

    if(is_true(self.fighters_fizz_saved_has_nitrogen))
    {
        self.has_nitrogen_cooled = true;
        self thread nitrogen_cooled_think();
    }

    if(is_true(self.fighters_fizz_saved_has_vigor_rush))
    {
        self.has_vigor_rush = true;
        self.vigor_rush_level = (isDefined(self.fighters_fizz_saved_vigor_lvl) && self.fighters_fizz_saved_vigor_lvl > 0) ? self.fighters_fizz_saved_vigor_lvl : 1;
        self.vigor_rush_price = 3000 * (self.vigor_rush_level + 1);
        self.can_buy_vigor_rush = true;
    }

    if(is_true(self.fighters_fizz_saved_has_crusaders))
    {
        self.has_crusaders_ale = true;
        self.crusaders_level = (isDefined(self.fighters_fizz_saved_crusaders_lvl) && self.fighters_fizz_saved_crusaders_lvl > 0) ? self.fighters_fizz_saved_crusaders_lvl : 1;
        self.crusaders_price = 2000 * (self.crusaders_level + 1);
        self.can_buy_crusaders_ale = true;
    }

    if(is_true(self.fighters_fizz_saved_has_no_bear))
    {
        self.has_no_bear_brew = true;
        if(is_true(self.fighters_fizz_saved_has_no_bear_upg))
        {
            self.has_no_bear_brew_upgrade = true;
            self.can_move_box_this_round = true;
        }
    }

    if(isDefined(self.fighters_fizz_saved_pack_a_box_lvl) && self.fighters_fizz_saved_pack_a_box_lvl > 0)
    {
        self.has_pack_a_box = true;
        self.pack_a_box_level = self.fighters_fizz_saved_pack_a_box_lvl;
        self.pack_a_box_price = 2500 * (self.pack_a_box_level + 1);
        if(self.pack_a_box_level >= 5)
            self.can_buy_pack_a_box = false;
        else
            self.can_buy_pack_a_box = true;
    }

    if(is_true(self.fighters_fizz_saved_has_timeslip))
    {
        self.has_timeslip = true;
        self.timeslip_level = self.fighters_fizz_saved_timeslip_lvl;
        if(self.timeslip_level >= 2)
            self.can_buy_timeslip = false;
        else
            self.can_buy_timeslip = true;
    }

    if(is_true(self.fighters_fizz_saved_has_guardian))
    {
        self.has_guardian_angel = true;
        self.guardian_angel_level = self.fighters_fizz_saved_guardian_lvl;
        self.guardian_angel_active = false;
        self.guardian_angel_charging = false;
        self.guardian_angel_kills = self.guardian_angel_kills_needed;
        if(self.guardian_angel_level >= 2)
            self.can_buy_guardian_angel = false;
        else
            self.can_buy_guardian_angel = true;
    }

    if(isDefined(saved_ext_custom) && saved_ext_custom.size > 0)
        self thread restore_external_custom_perks(saved_ext_custom);

    self.has_fighters_fizz = false;
    self.can_buy_fighters_fizz = true;

    self allowstand(true);
    self allowcrouch(true);
    self allowprone(true);
    self setstance("stand");
    expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
    self setmovespeedscale(expected_scale);
    self.fighters_fizz_restoring = false;
}

monitor_spent_points()
{
    level endon("end_game");
    for(;;)
    {
        level waittill("spent_points", player, points);
        if(isDefined(player) && isPlayer(player) && is_true(player.has_cashback) && isDefined(points) && points > 0)
        {
            rate = 0.20;
            if(isDefined(player.cashback_level))
            {
                if(player.cashback_level >= 4)
                    rate = 0.50;
                else if(player.cashback_level == 3)
                    rate = 0.45;
                else if(player.cashback_level == 2)
                    rate = 0.35;
            }

            refund = int(points * rate);
            if(refund > 0)
            {
                player maps\mp\zombies\_zm_score::add_to_player_score(refund);
                player.pers["score"] = player.score;
            }
        }
    }
}

repairman_barrier_override(player)
{
    if(!isDefined(player) || !isPlayer(player) || !is_true(player.has_repairman))
        return false;

    cost = 10;
    pts_multiplier = 10 * player.repairman_level;

    while(true)
    {
        players = get_players();
        if(maps\mp\zombies\_zm_blockers::player_fails_blocker_repair_trigger_preamble(player, players, self.unitrigger_stub.trigger, 0))
            break;

        if(isDefined(self.zbarrier))
        {
            chunk = maps\mp\zombies\_zm_utility::get_random_destroyed_chunk(self, self.barrier_chunks);
            if(isDefined(chunk))
            {
                if(!isDefined(self.zbarrier.repairman_chunks))
                    self.zbarrier.repairman_chunks = [];
                self.zbarrier.repairman_chunks[chunk] = player;
            }
            self thread maps\mp\zombies\_zm_blockers::replace_chunk(self, chunk, true, isdefined(player.pers_upgrades_awarded["board"]) && player.pers_upgrades_awarded["board"]);
        }
        else
        {
            chunk = maps\mp\zombies\_zm_utility::get_random_destroyed_chunk(self, self.barrier_chunks);
            if(isDefined(chunk.script_parameter) && (chunk.script_parameters == "repair_board" || chunk.script_parameters == "barricade_vents"))
            {
                if(isDefined(chunk.unbroken_section))
                {
                    chunk show();
                    chunk solid();
                    chunk.unbroken_section maps\mp\zombies\_zm_utility::self_delete();
                }
            }
            else
                chunk show();

            if(!isDefined(chunk.material) || chunk.material != "rock")
                chunk maps\mp\zombies\_zm_utility::play_sound_on_ent("rebuild_barrier_piece");
            playsoundatposition("zmb_cha_ching", (0, 0, 0));

            self thread maps\mp\zombies\_zm_blockers::replace_chunk(self, chunk, true, isdefined(player.pers_upgrades_awarded["board"]) && player.pers_upgrades_awarded["board"]);
        }

        if(isDefined(self.clip))
        {
            self.clip maps\mp\zombies\_zm_utility::enable_trigger();
            self.clip disconnectpaths();
        }
        else
            maps\mp\zombies\_zm_blockers::blocker_disconnect_paths(self.neg_start, self.neg_end);

        wait 0.15;

        if(!maps\mp\zombies\_zm_utility::is_player_valid(player))
            break;

        rr_mult = (isDefined(player.repairman_level) && player.repairman_level > 0) ? (10 * player.repairman_level) : 1;
        pc_mult = (isDefined(player.point_multiplier) && player.point_multiplier > 1) ? player.point_multiplier : 1;
        zm_mult = player maps\mp\zombies\_zm_score::get_points_multiplier(player);
        total_desired = int((cost * rr_mult) * pc_mult * zm_mult);

        score_before = player.score;
        player maps\mp\zombies\_zm_blockers::handle_post_board_repair_rewards(cost, self);
        score_awarded = player.score - score_before;

        points_to_add = total_desired - score_awarded;
        if(points_to_add > 0)
        {
            player maps\mp\zombies\_zm_score::add_to_player_score(points_to_add);
            player.pers["score"] = player.score;
        }

        if(maps\mp\zombies\_zm_utility::all_chunks_intact(self, self.barrier_chunks))
        {
            self notify("all_boards_repaired");
            return true;
        }

        if(maps\mp\zombies\_zm_utility::no_valid_repairable_boards(self, self.barrier_chunks))
        {
            self notify("no valid boards");
            return true;
        }
    }

    return true;
}

repairman_tear_chunk_callback(node, chunk)
{
    if(isDefined(level.original_zbarrier_tear_override) && level.original_zbarrier_tear_override != ::repairman_tear_chunk_callback)
    {
        self thread [[ level.original_zbarrier_tear_override ]](node, chunk);
    }

    if(!isDefined(node) || !isDefined(node.zbarrier))
        return;

    zbar = node.zbarrier;
    if(!isDefined(zbar.repairman_chunks) || !isDefined(zbar.repairman_chunks[chunk]))
        return;

    builder = zbar.repairman_chunks[chunk];
    zbar.repairman_chunks[chunk] = undefined;

    level thread repairman_watch_chunk_ripped(node, chunk, builder, self);
}

repairman_watch_chunk_ripped(node, chunk, builder, tearer_zombie)
{
    wait 0.2;

    explo_origin = undefined;
    if(isDefined(tearer_zombie) && isAlive(tearer_zombie))
        explo_origin = tearer_zombie.origin;
    else if(isDefined(node) && isDefined(node.zbarrier))
        explo_origin = node.zbarrier.origin;
    else
        return;

    if(isDefined(level._effect["exo_slam_explosion"]))
        playfx(level._effect["exo_slam_explosion"], explo_origin);
    else if(isDefined(level._effect["divetonuke_groundhit"]))
        playfx(level._effect["divetonuke_groundhit"], explo_origin);
    else
        playfx(loadfx("explosions/fx_default_explosion"), explo_origin);

    playsoundatposition("zmb_phdflop_explo", explo_origin);

    base_damage = 1200;
    if(isDefined(builder) && isPlayer(builder) && isDefined(builder.repairman_level) && builder.repairman_level > 0)
    {
        base_damage = 1200 * builder.repairman_level;
    }

    dam_mult = 1.0;
    if(isDefined(builder) && isPlayer(builder) && is_true(builder.has_dam_a_nade) && isDefined(builder.dam_a_nade_level) && builder.dam_a_nade_level > 0)
    {
        dam_mult = 2.0 * builder.dam_a_nade_level;
    }
    final_explo_damage = int(base_damage * dam_mult);

    attacker = builder;
    if(!isDefined(attacker) || !isPlayer(attacker))
        attacker = undefined;

    if(isDefined(tearer_zombie) && isAlive(tearer_zombie))
    {
        tearer_zombie dodamage(final_explo_damage, explo_origin, attacker, attacker, "none", "MOD_EXPLOSIVE");
        if(isAlive(tearer_zombie) && (!is_true(tearer_zombie.has_legs) || is_true(tearer_zombie.gibbed) || tearer_zombie.health <= 300))
        {
            tearer_zombie dodamage(tearer_zombie.health + 500, tearer_zombie.origin, attacker, attacker, "none", "MOD_EXPLOSIVE");
        }
    }

    zombies = getAiArray(level.zombie_team);
    if(isDefined(zombies))
    {
        for(i = 0; i < zombies.size; i++)
        {
            z = zombies[i];
            if(!isDefined(z) || !isAlive(z))
                continue;
            if(isDefined(tearer_zombie) && z == tearer_zombie)
                continue;

            if(distanceSquared(explo_origin, z.origin) <= 32400) // 180 units radius
            {
                z dodamage(final_explo_damage, explo_origin, attacker, attacker, "none", "MOD_EXPLOSIVE");
                if(isAlive(z) && (!is_true(z.has_legs) || is_true(z.gibbed) || z.health <= 300))
                {
                    z dodamage(z.health + 500, z.origin, attacker, attacker, "none", "MOD_EXPLOSIVE");
                }
            }
        }
    }
}

// =========================================================================
// Mystery Box, Der Wunderfizz & Pack-A-Punch Subsystems
// Perks: No Bear Brew, Pack-A-Box, Timeslip
// =========================================================================

init_multi_perks_magicbox()
{
    flag_wait("start_zombie_round_logic");
    wait 0.5;

    level.custom_pap_move_in = ::timeslip_pap_move_in;
    level.custom_pap_move_out = ::timeslip_pap_move_out;
    replacefunc(maps\mp\zombies\_zm_perks::third_person_weapon_upgrade, ::timeslip_third_person_weapon_upgrade);

    if(isDefined(level._zombiemode_chest_joker_chance_override_func))
        level.prev_multi_perks_joker_chance_func = level._zombiemode_chest_joker_chance_override_func;
    level._zombiemode_chest_joker_chance_override_func = ::multi_perks_chest_joker_chance_override;

    level thread multi_perks_wunderfizz_monitor();
    level thread multi_perks_no_bear_round_watcher();

    while(!isDefined(level.chests) || level.chests.size == 0)
        wait 0.5;

    for(i = 0; i < level.chests.size; i++)
    {
        level.chests[i] thread multi_perks_chest_monitor(i);
    }
}

multi_perks_chest_joker_chance_override(chance)
{
    user = undefined;
    if(isDefined(self.owner) && isDefined(self.owner.chest_user))
        user = self.owner.chest_user;
    else if(isDefined(self.chest_user))
        user = self.chest_user;

    if(isDefined(user) && isPlayer(user) && is_true(user.has_no_bear_brew))
    {
        return -1;
    }

    if(isDefined(level.prev_multi_perks_joker_chance_func))
        return [[ level.prev_multi_perks_joker_chance_func ]](chance);

    return chance;
}

multi_perks_get_pack_a_box_weapon(weap)
{
    if(!isDefined(weap) || !maps\mp\zombies\_zm_weapons::can_upgrade_weapon(weap))
        return weap;

    root = tolower(weap);
    root = maps\mp\zombies\_zm_weapons::get_base_name(root);

    if(!isDefined(level.zombie_weapons[root]) || !isDefined(level.zombie_weapons[root].upgrade_name))
        return weap;

    upg_base = level.zombie_weapons[root].upgrade_name;

    def_att = undefined;
    if(isDefined(level.zombie_weapons[root].default_attachment))
        def_att = level.zombie_weapons[root].default_attachment;

    addons = level.zombie_weapons[root].addon_attachments;

    valid_atts = [];
    if(isDefined(def_att) && def_att != "" && def_att != "none")
        valid_atts[valid_atts.size] = def_att;

    // Non-optic attachments cause invisible sights / misaligned ADS on these PaP weapons
    problem_weapons = [];
    problem_weapons["galil_zm"] = true;
    problem_weapons["fal_zm"] = true;
    problem_weapons["ak74u_zm"] = true;

    if(isDefined(addons) && addons.size > 0)
    {
        for(i = 0; i < addons.size; i++)
        {
            a = addons[i];
            if(!isDefined(a) || a == "" || a == "none")
                continue;

            if(isDefined(problem_weapons[root]))
            {
                if(a == "grip" || a == "selectfire" || a == "silencer" || a == "fmj" || a == "fastreload" || a == "extclip")
                    continue;
            }

            already_in = false;
            for(j = 0; j < valid_atts.size; j++)
            {
                if(valid_atts[j] == a)
                {
                    already_in = true;
                    break;
                }
            }
            if(!already_in)
                valid_atts[valid_atts.size] = a;
        }
    }

    if(valid_atts.size > 0)
    {
        chosen_att = valid_atts[randomint(valid_atts.size)];
        return upg_base + "+" + chosen_att;
    }

    return upg_base;
}

multi_perks_chest_monitor(chest_idx)
{
    level endon("game_ended");

    while(true)
    {
        self waittill("trigger", user);

        // Wait a frame so chest_user, weapon_out and _box_open settle
        wait 0.05;

        if(is_true(self.timeslip_in_progress) || is_true(self.grab_weapon_hint) || !is_true(self.weapon_out))
            continue;

        if(!isDefined(user) || !isPlayer(user) || !is_true(self._box_open))
            continue;

        if(is_true(user.has_timeslip))
        {
            is_instant = (isDefined(user.timeslip_level) && user.timeslip_level >= 2);
            self.timeslip_in_progress = true;

            if(!is_instant)
            {
                wait 0.75;
            }

            if(!is_true(self._box_open) || !is_true(self.weapon_out) || is_true(self.grab_weapon_hint) || flag("moving_chest_now"))
            {
                self.timeslip_in_progress = undefined;
                continue;
            }

            if(isDefined(self.zbarrier) && is_true(self._box_open) && !flag("moving_chest_now"))
            {
                rand = undefined;
                if(isDefined(user.pers_upgrades_awarded) && is_true(user.pers_upgrades_awarded["box_weapon"]))
                    rand = maps\mp\zombies\_zm_pers_upgrades_functions::pers_treasure_chest_choosespecialweapon(user);
                else
                    rand = maps\mp\zombies\_zm_magicbox::treasure_chest_chooseweightedrandomweapon(user);

                if(isDefined(user.pack_a_box_level) && user.pack_a_box_level > 0)
                {
                    pab_chance = user.pack_a_box_level * 20;
                    if(randomint(100) < pab_chance)
                    {
                        if(maps\mp\zombies\_zm_weapons::can_upgrade_weapon(rand))
                        {
                            upg = multi_perks_get_pack_a_box_weapon(rand);
                            if(isDefined(upg) && upg != "" && upg != rand)
                            {
                                rand = upg;
                                user playsoundtoplayer("zmb_perks_packa_ready", user);
                            }
                        }
                    }
                }

                self.zbarrier.weapon_string = rand;
                self.grab_weapon_name = rand;

                self.zbarrier notify("box_hacked_respin");
                wait 0.05;

                if(isDefined(self.zbarrier.weapon_model))
                {
                    self.zbarrier.weapon_model delete();
                    self.zbarrier.weapon_model = undefined;
                }
                if(isDefined(self.zbarrier.weapon_model_dw))
                {
                    self.zbarrier.weapon_model_dw delete();
                    self.zbarrier.weapon_model_dw = undefined;
                }
                self.zbarrier hidezbarrierpiece(3);
                self.zbarrier hidezbarrierpiece(4);
                self.zbarrier setzbarrierpiecestate(3, "closed");
                self.zbarrier setzbarrierpiecestate(4, "closed");

                v_float = (0, 0, 40);
                if(isDefined(level.custom_magicbox_float_height))
                    v_float = anglestoup(self.zbarrier.angles) * level.custom_magicbox_float_height;
                else
                    v_float = anglestoup(self.zbarrier.angles) * 40;

                self.zbarrier.weapon_model = maps\mp\zombies\_zm_utility::spawn_weapon_model(rand, undefined, self.zbarrier.origin + v_float, self.zbarrier.angles + vectorscale((0, 1, 0), 180.0));

                if(maps\mp\zombies\_zm_magicbox::weapon_is_dual_wield(rand))
                {
                    left_model = maps\mp\zombies\_zm_magicbox::get_left_hand_weapon_model_name(rand);
                    self.zbarrier.weapon_model_dw = maps\mp\zombies\_zm_utility::spawn_weapon_model(rand, left_model, self.zbarrier.weapon_model.origin - vectorscale((1, 1, 1), 3.0), self.zbarrier.weapon_model.angles);
                }

                self.zbarrier thread multi_perks_weapon_model_cleanup(self);
            }
        }
        else
        {
            self.zbarrier waittill_any("randomization_done", "box_hacked_respin");

            if(isDefined(user.pack_a_box_level) && user.pack_a_box_level > 0 && !flag("moving_chest_now"))
            {
                pab_chance = user.pack_a_box_level * 20;
                if(randomint(100) < pab_chance)
                {
                    weap = self.zbarrier.weapon_string;
                    if(isDefined(weap) && maps\mp\zombies\_zm_weapons::can_upgrade_weapon(weap))
                    {
                        upg = multi_perks_get_pack_a_box_weapon(weap);
                        if(isDefined(upg) && upg != "" && upg != weap)
                        {
                            self.zbarrier.weapon_string = upg;
                            self.grab_weapon_name = upg;
                            if(isDefined(self.zbarrier.weapon_model))
                                self.zbarrier.weapon_model setmodel(getweaponmodel(upg));
                            user playsoundtoplayer("zmb_perks_packa_ready", user);
                        }
                    }
                }
            }
        }
    }
}

multi_perks_weapon_model_cleanup(chest)
{
    self waittill_any("weapon_grabbed", "chest_accessed", "closed", "box_hacked_respin", "kill_chest_think");
    if(isDefined(chest))
    {
        chest.timeslip_in_progress = undefined;
    }
    if(isDefined(self.weapon_model))
    {
        self.weapon_model delete();
        self.weapon_model = undefined;
    }
    if(isDefined(self.weapon_model_dw))
    {
        self.weapon_model_dw delete();
        self.weapon_model_dw = undefined;
    }
    self hidezbarrierpiece(3);
    self hidezbarrierpiece(4);
    self setzbarrierpiecestate(3, "closed");
    self setzbarrierpiecestate(4, "closed");
}

multi_perks_inactive_box_watcher()
{
    self endon("disconnect");
    self endon("death");
    level endon("game_ended");

    prompt_active = false;
    prompt_target_type = undefined;
    trigger = undefined;

    while(true)
    {
        wait 0.2;

        if(is_true(self.afterlife))
        {
            if(isDefined(trigger))
            {
                trigger delete();
                trigger = undefined;
                prompt_active = false;
            }
            continue;
        }

        if(!is_true(self.has_no_bear_brew_upgrade))
            continue;

        if(!is_true(self.can_move_box_this_round))
            continue;

        target_chest = undefined;
        target_idx = -1;
        target_wunderfizz = undefined;

        if(isDefined(level.chests) && level.chests.size > 1)
        {
            for(i = 0; i < level.chests.size; i++)
            {
                c = level.chests[i];
                if(!isDefined(c) || !is_true(c.hidden))
                    continue;

                dist = 999999;
                if(isDefined(c.origin))
                    dist = distance(self.origin, c.origin);
                if(isDefined(c.zbarrier) && isDefined(c.zbarrier.origin))
                {
                    zdist = distance(self.origin, c.zbarrier.origin);
                    if(zdist < dist)
                        dist = zdist;
                }

                if(dist <= 90)
                {
                    target_chest = c;
                    target_idx = i;
                    break;
                }
            }
        }

        if(!isDefined(target_chest) && getdvar("mapname") == "zm_tomb")
        {
            wf_machines = getentarray("random_perk_machine", "targetname");
            if(isDefined(wf_machines))
            {
                for(i = 0; i < wf_machines.size; i++)
                {
                    m = wf_machines[i];
                    if(!isDefined(m) || is_true(m.is_current_ball_location))
                        continue;

                    if(distance(self.origin, m.origin) <= 90)
                    {
                        target_wunderfizz = m;
                        break;
                    }
                }
            }
        }

        if(isDefined(target_chest) && target_idx >= 0)
        {
            if(!prompt_active || prompt_target_type != "box")
            {
                if(isDefined(trigger))
                    trigger delete();
                prompt_active = true;
                prompt_target_type = "box";
                hint = "Hold ^3[{+activate}]^7 to Move Mystery Box Here [Once Per Round]";
                chest_pos = target_chest.origin;
                if(isDefined(target_chest.zbarrier) && isDefined(target_chest.zbarrier.origin))
                    chest_pos = target_chest.zbarrier.origin;
                trigger = self create_trigger_radius(hint, chest_pos + (0, 0, 30));
            }

            if(self useButtonPressed())
            {
                active_box = undefined;
                if(isDefined(level.chest_index) && isDefined(level.chests[level.chest_index]))
                    active_box = level.chests[level.chest_index];

                box_busy = false;
                if(isDefined(active_box))
                {
                    if(is_true(active_box._box_open) || is_true(active_box.weapon_out) || flag("moving_chest_now") || is_true(level.chest_moving))
                        box_busy = true;
                }
                if(flag("moving_chest_now") || is_true(level.chest_moving))
                    box_busy = true;
                if(isDefined(level.zombie_vars["zombie_powerup_fire_sale_on"]) && level.zombie_vars["zombie_powerup_fire_sale_on"])
                    box_busy = true;

                if(box_busy)
                {
                    self iprintln("^1Mystery Box is currently moving or in use!");
                    while(self useButtonPressed())
                        wait 0.05;
                }
                else
                {
                    self.can_move_box_this_round = false;
                    if(isDefined(trigger))
                    {
                        trigger delete();
                        trigger = undefined;
                    }
                    prompt_active = false;
                    prompt_target_type = undefined;

                    if(isDefined(active_box))
                    {
                        active_box maps\mp\zombies\_zm_magicbox::hide_chest(1);
                    }

                    level.chest_index = target_idx;
                    new_box = level.chests[target_idx];
                    new_box maps\mp\zombies\_zm_magicbox::show_chest();

                    if(isDefined(new_box.zbarrier) && isDefined(new_box.zbarrier.origin))
                        playfx(level._effect["poltergeist"], new_box.zbarrier.origin);

                    self playsoundtoplayer("zmb_cha_ching", self);

                    while(self useButtonPressed())
                        wait 0.05;
                }
            }
        }
        else if(isDefined(target_wunderfizz))
        {
            if(!prompt_active || prompt_target_type != "wunderfizz")
            {
                if(isDefined(trigger))
                    trigger delete();
                prompt_active = true;
                prompt_target_type = "wunderfizz";
                hint = "Hold ^3[{+activate}]^7 to Move Der Wunderfizz Here [Once Per Round]";
                trigger = self create_trigger_radius(hint, target_wunderfizz.origin + (0, 0, 30));
            }

            if(self useButtonPressed())
            {
                wf_machines = getentarray("random_perk_machine", "targetname");
                active_wf = undefined;
                if(isDefined(wf_machines))
                {
                    for(m_idx = 0; m_idx < wf_machines.size; m_idx++)
                    {
                        if(is_true(wf_machines[m_idx].is_current_ball_location))
                        {
                            active_wf = wf_machines[m_idx];
                            break;
                        }
                    }
                }

                wf_busy = false;
                if(is_true(level.wunderfizz_is_moving))
                    wf_busy = true;
                if(isDefined(active_wf) && (isDefined(active_wf.machine_user) || is_true(active_wf.is_moving)))
                    wf_busy = true;

                if(wf_busy)
                {
                    self iprintln("^1Der Wunderfizz is currently moving or in use!");
                    while(self useButtonPressed())
                        wait 0.05;
                }
                else
                {
                    self.can_move_box_this_round = false;
                    if(isDefined(trigger))
                    {
                        trigger delete();
                        trigger = undefined;
                    }
                    prompt_active = false;
                    prompt_target_type = undefined;

                    level.wunderfizz_is_moving = true;
                    if(isDefined(active_wf))
                    {
                        active_wf.is_current_ball_location = 0;
                        active_wf setclientfield("turn_on_location_indicator", 0);
                        active_wf setclientfield("turn_active_perk_light_red", 1);
                        active_wf setclientfield("turn_active_perk_light_green", 0);
                        active_wf setclientfield("turn_active_perk_ball_light", 0);
                        active_wf hidepart("j_ball");
                    }

                    level notify("machine_think");
                    level.random_perk_start_machine = target_wunderfizz;
                    target_wunderfizz thread custom_wunderfizz_machine_think();

                    playfx(level._effect["poltergeist"], target_wunderfizz.origin);
                    self playsoundtoplayer("zmb_cha_ching", self);

                    while(self useButtonPressed())
                        wait 0.05;
                }
            }
        }
        else
        {
            if(prompt_active)
            {
                if(isDefined(trigger))
                {
                    trigger delete();
                    trigger = undefined;
                }
                prompt_active = false;
                prompt_target_type = undefined;
            }
        }
    }
}

multi_perks_no_bear_round_watcher()
{
    level endon("game_ended");
    while(true)
    {
        level waittill_any("between_round_over", "start_of_round");
        players = get_players();
        if(isDefined(players))
        {
            for(i = 0; i < players.size; i++)
            {
                if(is_true(players[i].has_no_bear_brew_upgrade))
                    players[i].can_move_box_this_round = true;
            }
        }
    }
}

multi_perks_wunderfizz_monitor()
{
    level endon("game_ended");
    if(getdvar("mapname") != "zm_tomb")
        return;

    while(true)
    {
        machines = getentarray("random_perk_machine", "targetname");
        if(isDefined(machines))
        {
            players = get_players();
            for(i = 0; i < machines.size; i++)
            {
                m = machines[i];
                if(!isDefined(m.num_time_used) || !isDefined(m.num_til_moved))
                    continue;

                no_bear_active = false;
                if(isDefined(m.machine_user) && isPlayer(m.machine_user) && is_true(m.machine_user.has_no_bear_brew))
                    no_bear_active = true;

                if(!no_bear_active && isDefined(players))
                {
                    for(p = 0; p < players.size; p++)
                    {
                        if(is_true(players[p].has_no_bear_brew) && distance(players[p].origin, m.origin) <= 120)
                        {
                            no_bear_active = true;
                            break;
                        }
                    }
                }

                if(no_bear_active && m.num_time_used >= m.num_til_moved)
                {
                    m.num_til_moved = m.num_time_used + randomintrange(3, 7);
                }
            }
        }
        wait 0.2;
    }
}

timeslip_pap_move_in(trigger, origin_offset, angles_offset, perk_machine)
{
    level endon("Pack_A_Punch_off");
    trigger endon("pap_player_disconnected");

    rot_time = 0.35;
    wait_time = 0.5;
    move_time = 0.5;

    if(isDefined(trigger.pack_player) && is_true(trigger.pack_player.has_timeslip))
    {
        rot_time = 0.1;
        wait_time = 0.1;
        move_time = 0.15;
    }

    trigger.worldgun rotateto(self.angles + angles_offset + vectorscale((0, 1, 0), 90.0), rot_time, 0, 0);
    offsetdw = vectorscale((1, 1, 1), 3.0);

    if(isDefined(trigger.worldgun.worldgundw))
        trigger.worldgun.worldgundw rotateto(self.angles + angles_offset + vectorscale((0, 1, 0), 90.0), rot_time, 0, 0);

    wait(wait_time);
    trigger.worldgun moveto(self.origin + origin_offset, move_time, 0, 0);

    if(isDefined(trigger.worldgun.worldgundw))
        trigger.worldgun.worldgundw moveto(self.origin + origin_offset + offsetdw, move_time, 0, 0);
}

timeslip_pap_move_out(trigger, origin_offset, interact_offset)
{
    level endon("Pack_A_Punch_off");
    trigger endon("pap_player_disconnected");
    offsetdw = vectorscale((1, 1, 1), 3.0);

    if(!isDefined(trigger.worldgun))
        return;

    move_out_time = 0.5;
    wait_time = 0.5;

    if(isDefined(trigger.pack_player) && is_true(trigger.pack_player.has_timeslip))
    {
        move_out_time = 0.15;
        wait_time = 0.15;
    }

    trigger.worldgun moveto(self.origin + interact_offset, move_out_time, 0, 0);

    if(isDefined(trigger.worldgun.worldgundw))
        trigger.worldgun.worldgundw moveto(self.origin + interact_offset + offsetdw, move_out_time, 0, 0);

    wait(wait_time);

    if(!isDefined(trigger.worldgun))
        return;

    trigger.worldgun moveto(self.origin + origin_offset, level.packapunch_timeout, 0, 0);

    if(isDefined(trigger.worldgun.worldgundw))
        trigger.worldgun.worldgundw moveto(self.origin + origin_offset + offsetdw, level.packapunch_timeout, 0, 0);
}

timeslip_third_person_weapon_upgrade( current_weapon, upgrade_weapon, packa_rollers, perk_machine, trigger )
{
    level endon( "Pack_A_Punch_off" );
    trigger endon( "pap_player_disconnected" );
    rel_entity = trigger.perk_machine;
    origin_offset = ( 0, 0, 0 );
    angles_offset = ( 0, 0, 0 );
    origin_base = self.origin;
    angles_base = self.angles;

    if ( isdefined( rel_entity ) )
    {
        if ( isdefined( level.pap_interaction_height ) )
            origin_offset = ( 0, 0, level.pap_interaction_height );
        else
            origin_offset = vectorscale( ( 0, 0, 1 ), 35.0 );

        angles_offset = vectorscale( ( 0, 1, 0 ), 90.0 );
        origin_base = rel_entity.origin;
        angles_base = rel_entity.angles;
    }
    else
        rel_entity = self;

    forward = anglestoforward( angles_base + angles_offset );
    interact_offset = origin_offset + forward * -25;

    if ( !isdefined( perk_machine.fx_ent ) )
    {
        perk_machine.fx_ent = spawn( "script_model", origin_base + origin_offset + ( 0, 1, -34 ) );
        perk_machine.fx_ent.angles = angles_base + angles_offset;
        perk_machine.fx_ent setmodel( "tag_origin" );
        perk_machine.fx_ent linkto( perk_machine );
    }

    if ( isdefined( level._effect["packapunch_fx"] ) )
        fx = playfxontag( level._effect["packapunch_fx"], perk_machine.fx_ent, "tag_origin" );

    offsetdw = vectorscale( ( 1, 1, 1 ), 3.0 );
    weoptions = self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options( current_weapon );
    trigger.worldgun = maps\mp\zombies\_zm_utility::spawn_weapon_model( current_weapon, undefined, origin_base + interact_offset, self.angles, weoptions );
    worldgundw = undefined;

    if ( maps\mp\zombies\_zm_magicbox::weapon_is_dual_wield( current_weapon ) )
        worldgundw = maps\mp\zombies\_zm_utility::spawn_weapon_model( current_weapon, maps\mp\zombies\_zm_magicbox::get_left_hand_weapon_model_name( current_weapon ), origin_base + interact_offset + offsetdw, self.angles, weoptions );

    trigger.worldgun.worldgundw = worldgundw;

    if ( isdefined( level.custom_pap_move_in ) )
        perk_machine [[ level.custom_pap_move_in ]]( trigger, origin_offset, angles_offset, perk_machine );
    else
        perk_machine maps\mp\zombies\_zm_perks::pap_weapon_move_in( trigger, origin_offset, angles_offset );

    self playsound( "zmb_perks_packa_upgrade" );

    if ( isdefined( perk_machine.wait_flag ) )
        perk_machine.wait_flag rotateto( perk_machine.wait_flag.angles + vectorscale( ( 1, 0, 0 ), 179.0 ), 0.25, 0, 0 );

    pre_wait = 0.35;
    pap_wait = 3.0;
    player_to_check = undefined;
    if(isDefined(trigger.pack_player))
        player_to_check = trigger.pack_player;
    else if(isPlayer(self))
        player_to_check = self;

    if(isDefined(player_to_check) && is_true(player_to_check.has_timeslip))
    {
        is_instant = (isDefined(player_to_check.timeslip_level) && player_to_check.timeslip_level >= 2);
        pre_wait = is_instant ? 0.05 : 0.15;
        pap_wait = is_instant ? 0.2 : 0.75;
    }

    wait pre_wait;
    trigger.worldgun delete();

    if ( isdefined( worldgundw ) )
        worldgundw delete();

    wait pap_wait;

    if ( isdefined( self ) )
        self playsound( "zmb_perks_packa_ready" );
    else
        return undefined;

    upoptions = self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options( upgrade_weapon );
    trigger.current_weapon = current_weapon;
    trigger.upgrade_name = upgrade_weapon;
    trigger.worldgun = maps\mp\zombies\_zm_utility::spawn_weapon_model( upgrade_weapon, undefined, origin_base + origin_offset, angles_base + angles_offset + vectorscale( ( 0, 1, 0 ), 90.0 ), upoptions );
    worldgundw = undefined;

    if ( maps\mp\zombies\_zm_magicbox::weapon_is_dual_wield( upgrade_weapon ) )
        worldgundw = maps\mp\zombies\_zm_utility::spawn_weapon_model( upgrade_weapon, maps\mp\zombies\_zm_magicbox::get_left_hand_weapon_model_name( upgrade_weapon ), origin_base + origin_offset + offsetdw, angles_base + angles_offset + vectorscale( ( 0, 1, 0 ), 90.0 ), upoptions );

    trigger.worldgun.worldgundw = worldgundw;

    if ( isdefined( perk_machine.wait_flag ) )
        perk_machine.wait_flag rotateto( perk_machine.wait_flag.angles - vectorscale( ( 1, 0, 0 ), 179.0 ), 0.25, 0, 0 );

    if ( isdefined( level.custom_pap_move_out ) )
        rel_entity thread [[ level.custom_pap_move_out ]]( trigger, origin_offset, interact_offset );
    else
        rel_entity thread maps\mp\zombies\_zm_perks::pap_weapon_move_out( trigger, origin_offset, interact_offset );

    return trigger.worldgun;
}

init_custom_wunderfizz()
{
    level endon("game_ended");
    while(!isDefined(level.random_perk_start_machine))
        wait 0.5;

    wait 1.0;
    level notify("machine_think");
    level.random_perk_start_machine thread custom_wunderfizz_machine_think();
}

custom_wunderfizz_unitrigger_think( player )
{
    self endon( "kill_trigger" );

    while ( true )
    {
        self waittill( "trigger", player );
        self.stub.trigger_target notify( "trigger", player );
    }
}

custom_wunderfizz_bottle_motion()
{
    putouttime = 3;
    putbacktime = 10;
    v_float = anglestoforward(self.angles - (0, 90, 0)) * 10;
    if(!isDefined(self.bottle_spawn_location))
        return;

    self.bottle_spawn_location.origin = self.origin + (0, 0, 53);
    self.bottle_spawn_location.angles = self.angles;
    self.bottle_spawn_location.origin = self.bottle_spawn_location.origin - v_float;
    self.bottle_spawn_location moveto(self.bottle_spawn_location.origin + v_float, putouttime, putouttime * 0.5);
    self.bottle_spawn_location.angles = self.bottle_spawn_location.angles + (0, 0, 10);
    self.bottle_spawn_location rotateyaw(720, putouttime, putouttime * 0.5);
    self waittill("done_cycling");
    self.bottle_spawn_location.angles = self.angles;
    self.bottle_spawn_location moveto(self.bottle_spawn_location.origin - v_float, putbacktime, putbacktime * 0.5);
    self.bottle_spawn_location rotateyaw(90, putbacktime, putbacktime * 0.5);
}

custom_wunderfizz_bottle_cycling()
{
    self endon("done_cycling");
    if(!isDefined(level.perk_bottle_weapon_array) || !isDefined(self.bottle_spawn_location))
        return;

    array_key = getarraykeys(level.perk_bottle_weapon_array);
    while(true)
    {
        for(i = 0; i < array_key.size; i++)
        {
            if(isDefined(level.perk_bottle_weapon_array[array_key[i]].weapon))
                model = getweaponmodel(level.perk_bottle_weapon_array[array_key[i]].weapon);
            else
                model = getweaponmodel(level.perk_bottle_weapon_array[array_key[i]].perk_bottle);

            self.bottle_spawn_location setmodel(model);
            wait 0.2;
        }
    }
}

custom_wunderfizz_get_random_perk(player)
{
    if(isDefined(level._random_perk_machine_perk_list) && level._random_perk_machine_perk_list.size > 0)
    {
        keys = array_randomize(getarraykeys(level._random_perk_machine_perk_list));
        for(i = 0; i < keys.size; i++)
        {
            p = level._random_perk_machine_perk_list[keys[i]];
            if(!player hasPerk(p))
                return p;
        }
        return level._random_perk_machine_perk_list[keys[0]];
    }
    return "specialty_armorvest";
}

custom_wunderfizz_get_perk_model(perk)
{
    if(isDefined(level.machine_assets))
    {
        switch(perk)
        {
            case "specialty_armorvest": if(isDefined(level.machine_assets["juggernog"])) return getweaponmodel(level.machine_assets["juggernog"].weapon); break;
            case "specialty_quickrevive": if(isDefined(level.machine_assets["revive"])) return getweaponmodel(level.machine_assets["revive"].weapon); break;
            case "specialty_fastreload": if(isDefined(level.machine_assets["speedcola"])) return getweaponmodel(level.machine_assets["speedcola"].weapon); break;
            case "specialty_rof": if(isDefined(level.machine_assets["doubletap"])) return getweaponmodel(level.machine_assets["doubletap"].weapon); break;
            case "specialty_longersprint": if(isDefined(level.machine_assets["marathon"])) return getweaponmodel(level.machine_assets["marathon"].weapon); break;
            case "specialty_flakjacket": if(isDefined(level.machine_assets["divetonuke"])) return getweaponmodel(level.machine_assets["divetonuke"].weapon); break;
            case "specialty_deadshot": if(isDefined(level.machine_assets["deadshot"])) return getweaponmodel(level.machine_assets["deadshot"].weapon); break;
            case "specialty_additionalprimaryweapon": if(isDefined(level.machine_assets["additionalprimaryweapon"])) return getweaponmodel(level.machine_assets["additionalprimaryweapon"].weapon); break;
            case "specialty_scavenger": if(isDefined(level.machine_assets["tombstone"])) return getweaponmodel(level.machine_assets["tombstone"].weapon); break;
            case "specialty_finalstand": if(isDefined(level.machine_assets["whoswho"])) return getweaponmodel(level.machine_assets["whoswho"].weapon); break;
        }
    }
    return getweaponmodel("zombie_perk_bottle_jugg");
}

custom_wunderfizz_grab_check(player, random_perk)
{
    self endon("time_out_check");
    perk_is_bought = 0;

    while(!perk_is_bought)
    {
        self waittill("trigger", e_triggerer);

        if(e_triggerer == player)
        {
            if(isDefined(player.is_drinking) && player.is_drinking > 0)
            {
                wait 0.1;
                continue;
            }

            if(player.num_perks < player get_player_perk_purchase_limit())
                perk_is_bought = 1;
            else
            {
                self playsound("evt_perk_deny");
                player maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "sigh");
                self notify("time_out_or_perk_grab");
                flag_set("machine_can_reset");
                return;
            }
        }
    }

    player maps\mp\zombies\_zm_stats::increment_client_stat("grabbed_from_perk_random");
    player maps\mp\zombies\_zm_stats::increment_player_stat("grabbed_from_perk_random");
    self notify("grab_check");
    self notify("time_out_or_perk_grab");
    gun = player maps\mp\zombies\_zm_perks::perk_give_bottle_begin(random_perk);
    evt = player waittill_any_return("fake_death", "death", "player_downed", "weapon_change_complete");

    if(evt == "weapon_change_complete")
        player thread maps\mp\zombies\_zm_perks::wait_give_perk(random_perk, 1);

    player maps\mp\zombies\_zm_perks::perk_give_bottle_end(gun, random_perk);
    flag_set("machine_can_reset");
}

custom_wunderfizz_time_out_check()
{
    self endon("grab_check");
    wait 10.0;
    self notify("time_out_check");
    flag_set("machine_can_reset");
}

custom_wunderfizz_relocate()
{
    machines = getentarray("random_perk_machine", "targetname");
    if(!isDefined(machines) || machines.size <= 1)
        return;

    level.wunderfizz_is_moving = true;
    level endon("machine_think");

    do
        new_machine = machines[randomint(machines.size)];
    while(new_machine == level.random_perk_start_machine);

    level.random_perk_start_machine = new_machine;
    wait 10;
    level.wunderfizz_is_moving = false;
    new_machine thread custom_wunderfizz_machine_think();
}

custom_wunderfizz_machine_think()
{
    level notify("machine_think");
    level endon("machine_think");
    level.wunderfizz_is_moving = false;

    self show();
    self.num_time_used = 0;
    self.num_til_moved = randomintrange(4, 7);
    self.is_current_ball_location = 1;
    self setclientfield("turn_on_location_indicator", 1);
    self showpart("j_ball");
    self setclientfield("turn_active_perk_light_red", 0);
    self setclientfield("turn_active_perk_light_green", 1);
    self setclientfield("turn_active_perk_ball_light", 1);
    self setclientfield("zone_captured", 1);

    while(isDefined(self.is_locked) && self.is_locked)
        wait 1;

    while(true)
    {
        self waittill("trigger", player);
        flag_clear("machine_can_reset");
        level notify("pmmove");

        cost = 1500;
        if(isDefined(level._random_zombie_perk_cost))
            cost = level._random_zombie_perk_cost;

        if(player.score < cost)
        {
            self playsound("evt_perk_deny");
            player maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
            continue;
        }

        if(is_true(player.has_no_bear_brew) && self.num_time_used >= self.num_til_moved)
        {
            self.num_til_moved = self.num_time_used + randomintrange(3, 7);
        }

        if(self.num_time_used >= self.num_til_moved)
        {
            level notify("pmmove");
            self setclientfield("turn_on_location_indicator", 0);
            self.is_current_ball_location = 0;
            self setclientfield("turn_active_perk_light_red", 1);
            self setclientfield("turn_active_perk_light_green", 0);
            self setclientfield("turn_active_perk_ball_light", 0);
            self hidepart("j_ball");
            self playsound("zmb_rand_perk_leave");
            self thread custom_wunderfizz_relocate();
            break;
        }

        self.machine_user = player;
        self.num_time_used++;
        player maps\mp\zombies\_zm_stats::increment_client_stat("use_perk_random");
        player maps\mp\zombies\_zm_stats::increment_player_stat("use_perk_random");
        player maps\mp\zombies\_zm_score::minus_to_player_score(cost);

        if(isDefined(level.perk_random_vo_func_usemachine) && isDefined(player))
            player thread [[ level.perk_random_vo_func_usemachine ]]();

        while(true)
        {
            thread maps\mp\zombies\_zm_unitrigger::unregister_unitrigger(self.unitrigger_stub);
            random_perk = custom_wunderfizz_get_random_perk(player);
            self setclientfield("perk_bottle_cycle_state", 1);
            level notify("pmstrt");
            self playsound("zmb_rand_perk_start");
            self playloopsound("zmb_rand_perk_loop", 0.5);

            cycle_wait_before = 1.0;
            cycle_time = 3.0;
            if(is_true(player.has_timeslip))
            {
                is_instant = (isDefined(player.timeslip_level) && player.timeslip_level >= 2);
                cycle_wait_before = is_instant ? 0.05 : 0.25;
                cycle_time = is_instant ? 0.2 : 0.8;
            }

            wait cycle_wait_before;
            self thread custom_wunderfizz_bottle_cycling();
            self thread custom_wunderfizz_bottle_motion();
            model = custom_wunderfizz_get_perk_model(random_perk);
            wait cycle_time;
            self notify("done_cycling");
            self stoploopsound(1);
            self playsound("zmb_rand_perk_stop");

            if(is_true(player.has_no_bear_brew) && self.num_time_used >= self.num_til_moved)
            {
                self.num_til_moved = self.num_time_used + randomintrange(3, 7);
            }

            if(self.num_time_used >= self.num_til_moved)
            {
                if(isDefined(self.bottle_spawn_location))
                    self.bottle_spawn_location setmodel("t6_wpn_zmb_perk_bottle_bear_world");
                level notify("pmmove");
                wait 3;
                player maps\mp\zombies\_zm_score::add_to_player_score(cost);
                if(isDefined(self.bottle_spawn_location))
                    self.bottle_spawn_location setmodel("tag_origin");
                self setclientfield("perk_bottle_cycle_state", 0);
                self setclientfield("turn_on_location_indicator", 0);
                self.is_current_ball_location = 0;
                self setclientfield("turn_active_perk_light_red", 1);
                self setclientfield("turn_active_perk_light_green", 0);
                self setclientfield("turn_active_perk_ball_light", 0);
                self hidepart("j_ball");
                self.machine_user = undefined;
                thread maps\mp\zombies\_zm_unitrigger::register_static_unitrigger(self.unitrigger_stub, ::custom_wunderfizz_unitrigger_think);
                self playsound("zmb_rand_perk_leave");
                self thread custom_wunderfizz_relocate();
                break;
            }
            else
            {
                if(isDefined(self.bottle_spawn_location))
                    self.bottle_spawn_location setmodel(model);
            }

            self.grab_perk_hint = 1;
            thread maps\mp\zombies\_zm_unitrigger::register_static_unitrigger(self.unitrigger_stub, ::custom_wunderfizz_unitrigger_think);
            self thread custom_wunderfizz_grab_check(player, random_perk);
            self thread custom_wunderfizz_time_out_check();
            self waittill_either("grab_check", "time_out_check");
            self.grab_perk_hint = 0;
            thread maps\mp\zombies\_zm_unitrigger::unregister_unitrigger(self.unitrigger_stub);
            thread maps\mp\zombies\_zm_unitrigger::register_static_unitrigger(self.unitrigger_stub, ::custom_wunderfizz_unitrigger_think);
            level notify("pmstop");

            if(player.num_perks >= player get_player_perk_purchase_limit())
                player maps\mp\zombies\_zm_score::add_to_player_score(cost);

            self setclientfield("perk_bottle_cycle_state", 0);
            self.machine_user = undefined;
            if(isDefined(self.bottle_spawn_location))
                self.bottle_spawn_location setmodel("tag_origin");

            flag_set("machine_can_reset");
            break;
        }

        flag_wait("machine_can_reset");
    }
}

// =========================================================================
// Shared Solo, Out-of-Bounds Safety, and Fighter's Fizz / Down Priority
// =========================================================================

is_solo_lobby()
{
    return (flag("solo_game") || get_players().size <= 1);
}

is_player_out_of_bounds(smeansofdeath)
{
    if(!self maps\mp\zombies\_zm::in_enabled_playable_area() || self maps\mp\zombies\_zm::in_kill_brush())
        return true;

    if(!self isOnGround() && isDefined(smeansofdeath) && (smeansofdeath == "MOD_TRIGGER_HURT" || smeansofdeath == "MOD_FALLING"))
        return true;

    return false;
}

monitor_last_safe_position()
{
    self endon("disconnect");
    self endon("death");
    self notify("monitor_last_safe_pos_singleton");
    self endon("monitor_last_safe_pos_singleton");

    for(;;)
    {
        if(isAlive(self) && self.sessionstate != "spectator" && !self maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(self.afterlife) && !is_true(self.is_zombie) && !is_true(self.fighters_fizz_active) && !is_true(self.tombstone_solo_active))
        {
            if(self isOnGround() && self maps\mp\zombies\_zm::in_enabled_playable_area() && !self maps\mp\zombies\_zm::in_kill_brush())
            {
                self.last_safe_origin = self.origin;
                self.last_safe_angles = self.angles;
            }
        }
        wait 0.25;
    }
}

get_safe_respawn_point()
{
    res = spawnstruct();
    if(isDefined(self.last_safe_origin) && maps\mp\zombies\_zm_utility::check_point_in_enabled_zone(self.last_safe_origin, 1, getentarray("player_volume", "script_noteworthy")))
    {
        res.origin = self.last_safe_origin;
        res.angles = isDefined(self.last_safe_angles) ? self.last_safe_angles : self.angles;
        return res;
    }

    sp = self maps\mp\zombies\_zm_chugabud::chugabud_get_spawnpoint();
    if(isDefined(sp) && isDefined(sp.origin))
    {
        res.origin = sp.origin;
        res.angles = isDefined(sp.angles) ? sp.angles : self.angles;
        return res;
    }

    res.origin = self.origin;
    res.angles = self.angles;
    return res;
}

get_safe_whos_who_shadow_spawnpoint()
{
    sp = self maps\mp\zombies\_zm_chugabud::chugabud_get_spawnpoint();
    if(isDefined(sp) && isDefined(sp.origin))
        return sp;

    return self get_safe_respawn_point();
}

multi_perks_oob_monitor_callback()
{
    if(getdvar("mapname") == "zm_prison" && is_true(self.afterlife))
    {
        if(isDefined(level.original_player_oob_callback) && level.original_player_oob_callback != ::multi_perks_oob_monitor_callback)
            return self [[ level.original_player_oob_callback ]]();
        return 1;
    }

    // If downed in Fighter's Fizz or Solo Tombstone and pushed OOB, relocate safely without killing
    if(is_true(self.fighters_fizz_active) || is_true(self.tombstone_solo_active))
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
        self setvelocity((0, 0, 0));
        return 0;
    }

    has_oob_save = is_true(self.has_whos_who) || self hasPerk("specialty_finalstand")
        || is_true(self.has_fighters_fizz)
        || (self is_solo_lobby() && is_true(self.has_tombstone))
        || (self is_solo_lobby() && getdvar("mapname") != "zm_prison" && self hasPerk("specialty_quickrevive") && isDefined(self.lives) && self.lives > 0);

    if(has_oob_save)
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
        self setvelocity((0, 0, 0));
        self thread multi_perks_handle_oob_down(safe);
        return 0;
    }

    if(isDefined(level.original_player_oob_callback) && level.original_player_oob_callback != ::multi_perks_oob_monitor_callback)
        return self [[ level.original_player_oob_callback ]]();

    return 1;
}

multi_perks_handle_oob_down(safe)
{
    self endon("disconnect");
    self endon("death");

    if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || is_true(self.fighters_fizz_active) || is_true(self.tombstone_solo_active))
        return;

    self setorigin(safe.origin);
    self setplayerangles(safe.angles);
    self disableinvulnerability();
    self dodamage(self.health + 1000, safe.origin, undefined, undefined, "none", "MOD_FALLING");
}

fighters_fizz_prepare_lives(saved_lives)
{
    had_qr_now = self hasPerk("specialty_quickrevive") || is_true(self.had_quickrevive) || is_true(self.fighters_fizz_saved_has_muscle) || is_true(self.fighters_fizz_saved_has_repairman) || is_true(self.fighters_fizz_saved_has_no_bear) || (isDefined(self.fighters_fizz_saved_pack_a_box_lvl) && self.fighters_fizz_saved_pack_a_box_lvl > 0);
    if(!had_qr_now && isDefined(self.fighters_fizz_saved_perks))
    {
        foreach(sp in self.fighters_fizz_saved_perks)
        {
            if(sp == "specialty_quickrevive")
            {
                had_qr_now = true;
                break;
            }
        }
    }
    self.fighters_fizz_had_quickrevive = had_qr_now;
    self.fighters_fizz_saved_lives = isDefined(saved_lives) ? saved_lives : (isDefined(self.lives) ? self.lives : 0);

    if(getdvar("mapname") == "zm_prison")
    {
        if(!isDefined(self.motd_saved_afterlife_lives))
        {
            self.motd_saved_afterlife_lives = (isDefined(saved_lives) && saved_lives > 0) ? saved_lives : ((isDefined(self.lives) && self.lives > 0) ? self.lives : 1);
        }
        self.fighters_fizz_saved_lives = self.motd_saved_afterlife_lives;
        self.lives = 0;
        self.waiting_to_revive = 1;
    }
    else if(self.fighters_fizz_had_quickrevive || (self is_solo_lobby() && self.fighters_fizz_saved_lives > 0))
    {
        self.lives = 0;
    }
}

// =========================================================================
// Melee Compatibility Classifier & Crusaders Ale
// =========================================================================

classify_melee_damage(meansofdeath, weapon)
{
    if(isDefined(meansofdeath) && meansofdeath == "MOD_MELEE")
        return "melee";

    if(isDefined(weapon) && weapon != "none")
    {
        w = tolower(weapon);

        if(isDefined(meansofdeath) && meansofdeath == "MOD_IMPACT" && issubstr(w, "knife_ballistic"))
            return "ballistic_blade";

        if(issubstr(w, "one_inch_punch") || issubstr(w, "knife") || issubstr(w, "bowie") || issubstr(w, "sickle") || issubstr(w, "knuckles") || issubstr(w, "spoon") || issubstr(w, "spork") || issubstr(w, "_melee"))
            return "melee";

        if(issubstr(w, "staff_") && self ismeleeing())
            return "melee";
    }

    return "none";
}

crusaders_zombie_death()
{
    attacker = self.attacker;
    if(!isDefined(attacker) || !isPlayer(attacker))
    {
        if(isDefined(self.crusaders_last_melee_attacker) && isPlayer(self.crusaders_last_melee_attacker) && isDefined(self.crusaders_last_melee_time) && (GetTime() - self.crusaders_last_melee_time <= 250))
            attacker = self.crusaders_last_melee_attacker;
    }

    if(!isDefined(attacker) || !isPlayer(attacker) || !is_true(attacker.has_crusaders_ale) || !isDefined(attacker.crusaders_level) || attacker.crusaders_level <= 0)
        return;

    if(randomint(100) < 25)
    {
        attacker thread crusaders_heal_shield(0.10);
    }

    kind = attacker classify_melee_damage(self.damagemod, self.damageweapon);
    was_melee = (kind != "none") || (isDefined(self.crusaders_last_melee_attacker) && self.crusaders_last_melee_attacker == attacker && isDefined(self.crusaders_last_melee_time) && (GetTime() - self.crusaders_last_melee_time <= 250));

    if(!was_melee)
        return;

    melee_bonus = 80;
    if(isDefined(level.zombie_vars) && isDefined(level.zombie_vars["zombie_score_bonus_melee"]))
        melee_bonus = level.zombie_vars["zombie_score_bonus_melee"];

    base_kill_pts = maps\mp\zombies\_zm_score::get_zombie_death_player_points() + melee_bonus;
    zm_mult = attacker maps\mp\zombies\_zm_score::get_points_multiplier(attacker);
    pc_mult = (isDefined(attacker.point_multiplier) && attacker.point_multiplier > 1) ? attacker.point_multiplier : ((isDefined(attacker.multi_pointcrusher_counter) && attacker.multi_pointcrusher_counter > 0) ? (attacker.multi_pointcrusher_counter + 1) : 1);

    ca_pts_mult = 3 * attacker.crusaders_level;
    extra_pts = int(base_kill_pts * zm_mult * pc_mult * (ca_pts_mult - 1));
    if(extra_pts > 0)
    {
        attacker maps\mp\zombies\_zm_score::add_to_player_score(extra_pts);
        attacker.pers["score"] = attacker.score;
    }
}

crusaders_heal_shield(heal_fraction)
{
    if(!is_true(self.hasriotshield) || !isDefined(self.shielddamagetaken) || self.shielddamagetaken <= 0)
        return;

    damagemax = (isDefined(level.zombie_vars) && isDefined(level.zombie_vars["riotshield_hit_points"])) ? level.zombie_vars["riotshield_hit_points"] : 2250;
    old_lvl = isDefined(self.shield_damage_level) ? self.shield_damage_level : 0;

    heal_amt = int(damagemax * heal_fraction);
    if(heal_amt < 50)
        heal_amt = 50;

    self.shielddamagetaken -= heal_amt;
    if(self.shielddamagetaken <= 0)
    {
        self.shielddamagetaken = 0;
        if(isDefined(self.player_shield_reset_health))
            self [[ self.player_shield_reset_health ]]();
        return;
    }

    shieldhealth = int(100 * (damagemax - self.shielddamagetaken) / damagemax);
    new_lvl = (shieldhealth >= 50) ? 0 : ((shieldhealth >= 25) ? 2 : 3);
    if(new_lvl != old_lvl && isDefined(self.player_shield_apply_damage))
        self [[ self.player_shield_apply_damage ]](0, 0);
}

monitor_crusaders_round_repair()
{
    self endon("disconnect");
    self endon("death");
    self notify("crusaders_round_repair_singleton");
    self endon("crusaders_round_repair_singleton");

    for(;;)
    {
        level waittill("end_of_round");
        if(isAlive(self) && self.sessionstate != "spectator" && is_true(self.has_crusaders_ale) && is_true(self.hasriotshield) && isDefined(self.shielddamagetaken) && self.shielddamagetaken > 0)
        {
            if(isDefined(self.player_shield_reset_health))
                self [[ self.player_shield_reset_health ]]();
            else
                self.shielddamagetaken = 0;

            self iprintln("^2Crusaders Ale repaired your shield for the next round!");
        }
    }
}

// =========================================================================
// Unified Tombstone Snapshot, Restore, Solo Revive & Co-op Stash
// =========================================================================

capture_tombstone_snapshot(exclude_tombstone)
{
    snap = spawnstruct();
    snap.perks = [];
    perk_list = array("specialty_armorvest", "specialty_fastreload", "specialty_longersprint", "specialty_rof", "specialty_quickrevive", "specialty_additionalprimaryweapon", "specialty_deadshot", "specialty_flakjacket", "specialty_scavenger", "specialty_grenadepullback");
    foreach(p in perk_list)
    {
        if(self hasPerk(p))
            snap.perks[snap.perks.size] = p;
    }
    snap.perks = self append_custom_zm_perks(snap.perks);
    snap.ext_custom_perks = self capture_external_custom_perks();
    if(snap.ext_custom_perks.size == 0 && isDefined(self.whos_who_saved_ext_custom_perks) && self.whos_who_saved_ext_custom_perks.size > 0)
        snap.ext_custom_perks = self.whos_who_saved_ext_custom_perks;
    else if(snap.ext_custom_perks.size == 0 && isDefined(self.saved_ext_custom_perks) && self.saved_ext_custom_perks.size > 0)
        snap.ext_custom_perks = self.saved_ext_custom_perks;

    snap.multi_juggernog_counter = self.multi_juggernog_counter;
    snap.multi_speedcola_counter = self.multi_speedcola_counter;
    snap.multi_staminup_counter = self.multi_staminup_counter;
    snap.multi_mule_kick_counter = self.multi_mule_kick_counter;
    snap.weapon_limit_counter = self.weapon_limit_counter;
    snap.punchcola_damage_level = self.punchcola_damage_level;
    snap.doubletap_1_level = self.doubletap_1_level;
    snap.has_winters_wail = is_true(self.has_winters_wail);
    snap.has_muscle_milk = is_true(self.has_muscle_milk);
    snap.has_vulture = is_true(self.has_vulture);
    snap.vulture_level = isDefined(self.vulture_level) ? self.vulture_level : (snap.has_vulture ? 1 : 0);
    snap.has_jetpack = is_true(self.has_jetpack);
    snap.has_cashback = is_true(self.has_cashback);
    snap.cashback_level = isDefined(self.cashback_level) ? self.cashback_level : 0;
    snap.has_tactiquilla = is_true(self.has_tactiquilla);
    snap.tactiquilla_level = isDefined(self.tactiquilla_level) ? self.tactiquilla_level : 0;
    snap.has_repairman = is_true(self.has_repairman);
    snap.repairman_level = isDefined(self.repairman_level) ? self.repairman_level : 0;
    snap.has_ethereal_razor = is_true(self.has_ethereal_razor);
    snap.ethereal_razor_level = isDefined(self.ethereal_razor_level) ? self.ethereal_razor_level : 0;
    snap.has_dam_a_nade = is_true(self.has_dam_a_nade);
    snap.dam_a_nade_level = isDefined(self.dam_a_nade_level) ? self.dam_a_nade_level : 0;
    snap.multi_pointcrusher_counter = self.multi_pointcrusher_counter;
    snap.point_multiplier = self.point_multiplier;
    snap.pointcrusher_price = self.pointcrusher_price;
    snap.has_bandolier_bandit = is_true(self.has_bandolier_bandit);
    snap.bandolier_bandit_level = isDefined(self.bandolier_bandit_level) ? self.bandolier_bandit_level : 0;
    snap.bandolier_bandit_price = self.bandolier_bandit_price;
    snap.bandolier_stash = [];
    if(isDefined(self.bandolier_stash))
    {
        bkeys = getarraykeys(self.bandolier_stash);
        if(isDefined(bkeys))
        {
            foreach(bk in bkeys)
                snap.bandolier_stash[bk] = self.bandolier_stash[bk];
        }
    }
    snap.has_blood_bullets = is_true(self.has_blood_bullets);
    snap.has_nitrogen_cooled = is_true(self.has_nitrogen_cooled);
    snap.has_vigor_rush = is_true(self.has_vigor_rush);
    snap.vigor_rush_level = isDefined(self.vigor_rush_level) ? self.vigor_rush_level : (snap.has_vigor_rush ? 1 : 0);
    snap.has_crusaders_ale = is_true(self.has_crusaders_ale);
    snap.crusaders_level = isDefined(self.crusaders_level) ? self.crusaders_level : (snap.has_crusaders_ale ? 1 : 0);
    snap.has_no_bear_brew = is_true(self.has_no_bear_brew);
    snap.has_no_bear_brew_upgrade = is_true(self.has_no_bear_brew_upgrade);
    snap.pack_a_box_level = isDefined(self.pack_a_box_level) ? self.pack_a_box_level : 0;
    snap.has_timeslip = is_true(self.has_timeslip);
    snap.timeslip_level = isDefined(self.timeslip_level) ? self.timeslip_level : 0;
    snap.has_guardian_angel = is_true(self.has_guardian_angel);
    snap.guardian_angel_level = isDefined(self.guardian_angel_level) ? self.guardian_angel_level : 0;
    snap.has_tombstone = (!is_true(exclude_tombstone) && is_true(self.has_tombstone));

    snap.multi_pap_levels = [];
    if(isDefined(self.multi_pap_levels))
    {
        pkeys = getarraykeys(self.multi_pap_levels);
        if(isDefined(pkeys))
        {
            foreach(pk in pkeys)
                snap.multi_pap_levels[pk] = self.multi_pap_levels[pk];
        }
    }

    snap.primaries = [];
    snap.active_weapon = undefined;
    cur_w = self getcurrentweapon();
    if(isDefined(cur_w) && cur_w != "none" && !maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(cur_w))
        snap.active_weapon = cur_w;

    primaries = self getweaponslistprimaries();
    if(isDefined(primaries))
    {
        foreach(w in primaries)
        {
            if(!isDefined(w) || w == "none")
                continue;
            wd = spawnstruct();
            wd.name = w;
            wd.clip = self getweaponammoclip(w);
            wd.stock = self getweaponammostock(w);
            wd.stash = (isDefined(snap.bandolier_stash) && isDefined(snap.bandolier_stash[w])) ? snap.bandolier_stash[w] : 0;
            wd.pap_level = self get_weapon_pap_level(w);
            snap.primaries[snap.primaries.size] = wd;
        }
    }

    snap.melee_weapon = self maps\mp\zombies\_zm_utility::get_player_melee_weapon();
    snap.lethal = self maps\mp\zombies\_zm_utility::get_player_lethal_grenade();
    snap.lethal_clip = (isDefined(snap.lethal) && snap.lethal != "" && self hasweapon(snap.lethal)) ? self getweaponammoclip(snap.lethal) : 0;
    snap.tactical = self maps\mp\zombies\_zm_utility::get_player_tactical_grenade();
    snap.tactical_clip = (isDefined(snap.tactical) && snap.tactical != "" && self hasweapon(snap.tactical)) ? self getweaponammoclip(snap.tactical) : 0;
    snap.mine = self maps\mp\zombies\_zm_utility::get_player_placeable_mine();
    snap.mine_clip = (isDefined(snap.mine) && snap.mine != "" && self hasweapon(snap.mine)) ? self getweaponammoclip(snap.mine) : 0;
    snap.hasriotshield = is_true(self.hasriotshield);
    return snap;
}

restore_perks_from_snapshot(snap, restore_qr, restore_tombstone)
{
    if(!isDefined(snap))
        return;

    // Restore Mule Kick first so multi-weapon limits apply before weapons are given
    if(isDefined(snap.multi_mule_kick_counter))
    {
        self.multi_mule_kick_counter = snap.multi_mule_kick_counter;
        self.mule_kick_price = self.starting_mule_kick_price * self.multi_mule_kick_counter;
    }
    if(isDefined(snap.weapon_limit_counter))
        self.weapon_limit_counter = snap.weapon_limit_counter;

    if(isDefined(snap.perks))
    {
        foreach(p in snap.perks)
        {
            if(p == "specialty_additionalprimaryweapon" && !self hasPerk(p))
            {
                self maps\mp\zombies\_zm_perks::give_perk(p);
                break;
            }
        }
    }

    if(is_true(restore_qr))
    {
        has_qr_in_snap = false;
        if(isDefined(snap.perks))
        {
            foreach(p in snap.perks)
            {
                if(p == "specialty_quickrevive")
                {
                    has_qr_in_snap = true;
                    break;
                }
            }
        }
        if(has_qr_in_snap)
        {
            self.had_quickrevive = true;
            if(!self hasPerk("specialty_quickrevive"))
            {
                saved_solo_lives = level.solo_lives_given;
                level.solo_game_free_player_quickrevive = 1;
                self maps\mp\zombies\_zm_perks::give_perk("specialty_quickrevive");
                if(isDefined(saved_solo_lives))
                    level.solo_lives_given = saved_solo_lives;
                if(isDefined(level.solo_lives_given) && level.solo_lives_given < 3 && flag_exists("solo_revive") && flag("solo_revive"))
                    flag_clear("solo_revive");
            }
        }
    }

    if(isDefined(snap.perks))
    {
        foreach(p in snap.perks)
        {
            if(p == "specialty_additionalprimaryweapon" || p == "specialty_quickrevive" || p == "specialty_finalstand")
                continue;
            if(!self hasPerk(p))
                self maps\mp\zombies\_zm_perks::give_perk(p);
        }
    }

    if(isDefined(snap.multi_juggernog_counter) && snap.multi_juggernog_counter > 1)
    {
        self.multi_juggernog_counter = snap.multi_juggernog_counter;
        self.jugger_price = self.starting_jugger_price * self.multi_juggernog_counter;
        self.maxhealth = 250 + ((self.multi_juggernog_counter - 1) * 150);
        self.health = self.maxhealth;
    }

    if(isDefined(snap.multi_speedcola_counter) && snap.multi_speedcola_counter > 0)
    {
        self.multi_speedcola_counter = snap.multi_speedcola_counter;
        self.speedcola_price = self.starting_speedcola_price * (self.multi_speedcola_counter + 1);
    }

    if(isDefined(snap.multi_staminup_counter) && snap.multi_staminup_counter > 0)
    {
        self.multi_staminup_counter = snap.multi_staminup_counter;
        self.staminup_price = self.starting_staminup_price * (self.multi_staminup_counter + 1);
        self setperk("specialty_unlimitedsprint");
        self setclientdvar("player_sprintUnlimited", "1");
        self setclientdvar("player_sprintTime", "999.0");
    }

    if(isDefined(snap.punchcola_damage_level) && snap.punchcola_damage_level > 1)
    {
        self.punchcola_damage_level = snap.punchcola_damage_level;
        self.multi_punchcola_counter = self.punchcola_damage_level;
        self.punchcola_price = self.starting_punchcola_price * self.multi_punchcola_counter;
    }

    if(isDefined(snap.doubletap_1_level) && snap.doubletap_1_level > 0)
    {
        self.has_doubletap_1 = true;
        self.doubletap_1_level = snap.doubletap_1_level;
        self.doubletap_1_price = self.starting_doubletap_1_price * (self.doubletap_1_level + 1);
    }

    if(is_true(snap.has_winters_wail))
    {
        self.has_winters_wail = true;
        self.winters_wail_charges = 3;
    }

    if(is_true(snap.has_muscle_milk))
    {
        self.has_muscle_milk = true;
        self.muscle_milk_cooldown = false;
        self notify("muscle_milk_restart");
        self thread monitor_muscle_milk();
    }

    if(is_true(snap.has_vulture))
    {
        self.has_vulture = true;
        self.vulture_level = (snap.vulture_level > 0) ? snap.vulture_level : 1;
        self.vulture_price = 3000 * self.vulture_level;
        self.can_buy_vulture = true;
    }

    if(is_true(snap.has_jetpack))
    {
        self.has_jetpack = true;
        self thread init_jetpack();
    }

    if(is_true(snap.has_cashback))
    {
        self.has_cashback = true;
        self.cashback_level = snap.cashback_level;
        self.cashback_price = (self.cashback_level >= 1) ? 2000 : 3000;
        self.can_buy_cashback = (self.cashback_level < 4);
    }

    if(is_true(snap.has_tactiquilla))
    {
        self.has_tactiquilla = true;
        self.tactiquilla_level = snap.tactiquilla_level;
        self thread tactiquilla_sprint_fire_think();
        self thread tactiquilla_ammo_refund_think();
    }

    if(is_true(snap.has_repairman))
    {
        self.has_repairman = true;
        self.repairman_level = snap.repairman_level;
        self.repairman_price = 2000 * (self.repairman_level + 1);
    }

    if(is_true(snap.has_ethereal_razor))
    {
        self.has_ethereal_razor = true;
        self.ethereal_razor_level = snap.ethereal_razor_level;
        self.ethereal_razor_price = 3000 * (self.ethereal_razor_level + 1);
    }

    if(is_true(snap.has_dam_a_nade))
    {
        self.has_dam_a_nade = true;
        self.dam_a_nade_level = snap.dam_a_nade_level;
        self.dam_a_nade_price = 2500 * (self.dam_a_nade_level + 1);
    }

    if(isDefined(snap.multi_pointcrusher_counter) && snap.multi_pointcrusher_counter > 0)
    {
        self.multi_pointcrusher_counter = snap.multi_pointcrusher_counter;
        self.point_multiplier = snap.point_multiplier;
        if(isDefined(snap.pointcrusher_price))
            self.pointcrusher_price = snap.pointcrusher_price;
    }

    if(is_true(snap.has_bandolier_bandit))
    {
        self.has_bandolier_bandit = true;
        self.bandolier_bandit_level = snap.bandolier_bandit_level;
        self.bandolier_bandit_price = snap.bandolier_bandit_price;
        if(isDefined(snap.bandolier_stash))
            self.bandolier_stash = snap.bandolier_stash;
        self thread bandolier_bandit_think();
    }

    if(is_true(snap.has_blood_bullets))
    {
        self.has_blood_bullets = true;
        self thread blood_bullets_think();
    }

    if(is_true(snap.has_nitrogen_cooled))
    {
        self.has_nitrogen_cooled = true;
        self thread nitrogen_cooled_think();
    }

    if(is_true(snap.has_vigor_rush))
    {
        self.has_vigor_rush = true;
        self.vigor_rush_level = (snap.vigor_rush_level > 0) ? snap.vigor_rush_level : 1;
        self.vigor_rush_price = 3000 * (self.vigor_rush_level + 1);
        self.can_buy_vigor_rush = true;
    }

    if(is_true(snap.has_crusaders_ale))
    {
        self.has_crusaders_ale = true;
        self.crusaders_level = (snap.crusaders_level > 0) ? snap.crusaders_level : 1;
        self.crusaders_price = 2000 * (self.crusaders_level + 1);
        self.can_buy_crusaders_ale = true;
    }

    if(is_true(snap.has_no_bear_brew))
    {
        self.has_no_bear_brew = true;
        if(is_true(snap.has_no_bear_brew_upgrade))
        {
            self.has_no_bear_brew_upgrade = true;
            self.can_move_box_this_round = true;
        }
    }

    if(isDefined(snap.pack_a_box_level) && snap.pack_a_box_level > 0)
    {
        self.has_pack_a_box = true;
        self.pack_a_box_level = snap.pack_a_box_level;
        self.pack_a_box_price = 2500 * (self.pack_a_box_level + 1);
        self.can_buy_pack_a_box = (self.pack_a_box_level < 5);
    }

    if(is_true(snap.has_timeslip))
    {
        self.has_timeslip = true;
        self.timeslip_level = snap.timeslip_level;
        self.can_buy_timeslip = (self.timeslip_level < 2);
    }

    if(is_true(snap.has_guardian_angel))
    {
        self.has_guardian_angel = true;
        self.guardian_angel_level = snap.guardian_angel_level;
        self.guardian_angel_active = false;
        self.guardian_angel_charging = false;
        self.guardian_angel_kills = self.guardian_angel_kills_needed;
        self.can_buy_guardian_angel = (self.guardian_angel_level < 2);
    }

    if(is_true(restore_tombstone) && is_true(snap.has_tombstone))
    {
        self.has_tombstone = true;
        self.can_buy_tombstone = false;
    }
    else
    {
        self.has_tombstone = false;
        if(self hasPerk("specialty_fastreload"))
            self.can_buy_tombstone = true;
    }

    if(isDefined(snap.ext_custom_perks) && snap.ext_custom_perks.size > 0)
        self thread restore_external_custom_perks(snap.ext_custom_perks);
}

restore_weapons_from_snapshot(snap)
{
    if(!isDefined(snap))
        return;

    if(isDefined(snap.multi_pap_levels))
    {
        pkeys = getarraykeys(snap.multi_pap_levels);
        if(isDefined(pkeys))
        {
            if(!isDefined(self.multi_pap_levels))
                self.multi_pap_levels = [];
            foreach(pk in pkeys)
                self.multi_pap_levels[pk] = snap.multi_pap_levels[pk];
        }
    }

    if(isDefined(snap.primaries) && snap.primaries.size > 0)
    {
        cur_primaries = self getweaponslistprimaries();
        if(isDefined(cur_primaries))
        {
            foreach(cw in cur_primaries)
                self takeweapon(cw);
        }

        wait_network_frame();

        foreach(wd in snap.primaries)
        {
            if(!isDefined(wd) || !isDefined(wd.name) || wd.name == "none")
                continue;

            opts = self maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(wd.name);
            self giveweapon(wd.name, 0, opts);
            if(isDefined(wd.pap_level) && wd.pap_level >= 1)
                self set_weapon_pap_level(wd.name, wd.pap_level);
            self setweaponammoclip(wd.name, isDefined(wd.clip) ? wd.clip : weaponclipsize(wd.name));
            self setweaponammostock(wd.name, isDefined(wd.stock) ? wd.stock : weaponstartammo(wd.name));
            if(isDefined(wd.stash) && wd.stash > 0)
            {
                if(!isDefined(self.bandolier_stash))
                    self.bandolier_stash = [];
                self.bandolier_stash[wd.name] = wd.stash;
            }
        }

        if(isDefined(snap.active_weapon) && self hasweapon(snap.active_weapon))
            self switchtoweapon(snap.active_weapon);
        else if(isDefined(snap.primaries[0]) && self hasweapon(snap.primaries[0].name))
            self switchtoweapon(snap.primaries[0].name);
    }

    if(isDefined(snap.melee_weapon) && snap.melee_weapon != "" && snap.melee_weapon != "none" && snap.melee_weapon != "knife_zm")
    {
        self giveweapon(snap.melee_weapon);
        self maps\mp\zombies\_zm_utility::set_player_melee_weapon(snap.melee_weapon);
    }

    if(isDefined(snap.lethal) && snap.lethal != "" && snap.lethal_clip > 0)
    {
        if(!self hasweapon(snap.lethal))
            self giveweapon(snap.lethal);
        self setweaponammoclip(snap.lethal, snap.lethal_clip);
    }

    if(isDefined(snap.tactical) && snap.tactical != "" && snap.tactical_clip > 0)
    {
        if(snap.tactical == "cymbal_monkey_zm" && maps\mp\zombies\_zm_weap_cymbal_monkey::cymbal_monkey_exists())
        {
            self maps\mp\zombies\_zm_weap_cymbal_monkey::player_give_cymbal_monkey();
            self setweaponammoclip("cymbal_monkey_zm", snap.tactical_clip);
        }
        else
        {
            self giveweapon(snap.tactical);
            self maps\mp\zombies\_zm_utility::set_player_tactical_grenade(snap.tactical);
            self setweaponammoclip(snap.tactical, snap.tactical_clip);
        }
    }

    if(isDefined(snap.mine) && snap.mine != "" && snap.mine_clip > 0)
    {
        self giveweapon(snap.mine);
        self maps\mp\zombies\_zm_utility::set_player_placeable_mine(snap.mine);
        self setactionslot(4, "weapon", snap.mine);
        self setweaponammoclip(snap.mine, snap.mine_clip);
    }

    if(is_true(snap.hasriotshield) && isDefined(level.riotshield_name))
    {
        self maps\mp\zombies\_zm_equipment::equipment_give(level.riotshield_name);
        if(isDefined(self.player_shield_reset_health))
            self [[ self.player_shield_reset_health ]]();
    }
}

tombstone_clear_endgame_on_death()
{
    self endon("tombstone_solo_finished");
    self waittill_any("death", "disconnect");
    level.no_end_game_check = undefined;
}

tombstone_solo_begin_down()
{
    self.tombstone_solo_snap = self capture_tombstone_snapshot(true);
    self.tombstone_saved_lives = self.lives;
    if(getdvar("mapname") == "zm_prison" && !isDefined(self.motd_saved_afterlife_lives))
        self.motd_saved_afterlife_lives = (isDefined(self.lives) && self.lives > 0) ? self.lives : 1;

    self.lives = 0;
    if(getdvar("mapname") == "zm_prison")
        self.waiting_to_revive = 1;

    self.bleedout_time = 30.0;
    self.tombstone_solo_active = true;
    self.fighters_fizz_restoring = true;
    level.no_end_game_check = 1;
    self thread tombstone_clear_endgame_on_death();
    self thread tombstone_solo_revive_thread();
}

tombstone_solo_revive_thread()
{
    self endon("disconnect");
    self endon("death");

    for(i = 0; i < 20; i++)
    {
        if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
            break;
        wait 0.05;
    }

    self.bleedout_time = 30.0;
    self iprintlnbold("^5[TOMBSTONE SODA]^7 Self-reviving with all perks...");
    wait 2.0;

    if(self is_player_out_of_bounds(undefined))
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
    }

    snap = self.tombstone_solo_snap;
    saved_lives = self.tombstone_saved_lives;
    self.tombstone_solo_snap = undefined;
    self.tombstone_saved_lives = undefined;

    if(isDefined(self.motd_saved_afterlife_lives))
    {
        self.lives = self.motd_saved_afterlife_lives;
        self.motd_saved_afterlife_lives = undefined;
    }
    else if(isDefined(saved_lives))
    {
        self.lives = saved_lives;
    }

    if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
    {
        self maps\mp\zombies\_zm_laststand::auto_revive(self);
        while(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
            wait 0.05;
    }

    self enableinvulnerability();
    wait 0.2;
    self.has_tombstone = false;
    self.can_buy_tombstone = false;
    self allowstand(true);
    self allowcrouch(true);
    self allowprone(true);
    self setstance("stand");
    self playsound("zmb_perks_packa_ready");
    self restore_perks_from_snapshot(snap, true, false);
    if(getdvar("mapname") == "zm_prison" && isDefined(self.lives))
        self setclientfieldtoplayer("player_lives", self.lives);
    if(!isDefined(self.tactiquilla_active_speed_scale))
    {
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);
    }

    self disableinvulnerability();
    self.fighters_fizz_restoring = false;
    self.tombstone_solo_active = false;
    level.no_end_game_check = undefined;
    self notify("tombstone_solo_finished");
    self iprintlnbold("^2Tombstone Soda Activated! All perks preserved (Tombstone spent)!");
}

tombstone_solo_finish_after_shadow_down(saved_lives, safe_origin)
{
    self endon("disconnect");
    self endon("death");

    snap = self capture_tombstone_snapshot(true);
    self.tombstone_solo_snap = snap;
    self.tombstone_saved_lives = isDefined(saved_lives) ? saved_lives : self.lives;
    if(getdvar("mapname") == "zm_prison" && !isDefined(self.motd_saved_afterlife_lives))
        self.motd_saved_afterlife_lives = (isDefined(saved_lives) && saved_lives > 0) ? saved_lives : ((isDefined(self.lives) && self.lives > 0) ? self.lives : 1);

    self.lives = 0;
    if(getdvar("mapname") == "zm_prison")
        self.waiting_to_revive = 1;

    self.bleedout_time = 30.0;
    self.tombstone_solo_active = true;
    self.fighters_fizz_restoring = true;
    level.no_end_game_check = 1;
    self.whos_who_finishing = false;
    self thread tombstone_clear_endgame_on_death();

    if(!self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
        self thread maps\mp\zombies\_zm_laststand::playerlaststand(undefined, undefined, 1000, "MOD_SUICIDE", "none", (1,0,0), "none", 0, 0);

    self thread tombstone_solo_revive_thread();
}

tombstone_solo_revive_from_bleedout(had_qr, saved_lives)
{
    self endon("disconnect");
    self endon("death");

    self.tombstone_solo_active = true;
    self.fighters_fizz_restoring = true;
    level.no_end_game_check = 1;
    self thread tombstone_clear_endgame_on_death();

    if(self is_player_out_of_bounds(undefined))
    {
        safe = self get_safe_respawn_point();
        self setorigin(safe.origin);
        self setplayerangles(safe.angles);
    }

    if(isDefined(self.motd_saved_afterlife_lives))
    {
        self.lives = self.motd_saved_afterlife_lives;
        self.motd_saved_afterlife_lives = undefined;
    }
    else if(isDefined(saved_lives))
    {
        self.lives = saved_lives;
    }

    // Exit laststand before bleedout timer forces spectator
    self allowstand(true);
    self allowcrouch(true);
    self allowprone(true);
    self setstance("stand");
    if(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
    {
        self maps\mp\zombies\_zm_laststand::auto_revive(self);
        while(self maps\mp\zombies\_zm_laststand::player_is_in_laststand())
            wait 0.05;
    }

    self enableinvulnerability();
    self iprintlnbold("^5[TOMBSTONE SODA]^7 Self-reviving with all perks...");
    wait 0.8;

    self.has_tombstone = false;
    self.can_buy_tombstone = false;
    self playsound("zmb_perks_packa_ready");

    if(!is_true(had_qr) && (is_true(self.had_quickrevive) || is_true(self.fighters_fizz_saved_has_muscle) || is_true(self.fighters_fizz_saved_has_repairman) || is_true(self.fighters_fizz_saved_has_no_bear) || (isDefined(self.fighters_fizz_saved_pack_a_box_lvl) && self.fighters_fizz_saved_pack_a_box_lvl > 0)))
        had_qr = true;

    if(is_true(had_qr))
    {
        self.had_quickrevive = true;
        saved_solo_lives = level.solo_lives_given;
        if(!self hasPerk("specialty_quickrevive"))
        {
            level.solo_game_free_player_quickrevive = 1;
            self maps\mp\zombies\_zm_perks::give_perk("specialty_quickrevive");
            if(isDefined(saved_solo_lives))
                level.solo_lives_given = saved_solo_lives;
            if(isDefined(level.solo_lives_given) && level.solo_lives_given < 3 && flag_exists("solo_revive") && flag("solo_revive"))
                flag_clear("solo_revive");
        }
    }

    if(isDefined(self.fighters_fizz_saved_multi_mule))
    {
        self.multi_mule_kick_counter = self.fighters_fizz_saved_multi_mule;
        self.mule_kick_price = self.starting_mule_kick_price * self.multi_mule_kick_counter;
    }
    if(isDefined(self.fighters_fizz_saved_weapon_limit))
        self.weapon_limit_counter = self.fighters_fizz_saved_weapon_limit;
    if(isDefined(self.fighters_fizz_saved_perks))
    {
        foreach(p in self.fighters_fizz_saved_perks)
        {
            if(p == "specialty_additionalprimaryweapon" && !self hasPerk(p))
                self maps\mp\zombies\_zm_perks::give_perk(p);
        }
        foreach(p in self.fighters_fizz_saved_perks)
        {
            if(p == "specialty_quickrevive" || p == "specialty_additionalprimaryweapon" || p == "specialty_finalstand")
                continue;
            if(!self hasPerk(p))
                self maps\mp\zombies\_zm_perks::give_perk(p);
        }
    }

    if(isDefined(self.fighters_fizz_coop_snapshot))
    {
        self restore_perks_from_snapshot(self.fighters_fizz_coop_snapshot, had_qr, false);
        self.fighters_fizz_coop_snapshot = undefined;
    }
    else if(isDefined(self.fighters_fizz_saved_ext_custom_perks) && self.fighters_fizz_saved_ext_custom_perks.size > 0)
    {
        self thread restore_external_custom_perks(self.fighters_fizz_saved_ext_custom_perks);
    }
    self.fighters_fizz_saved_ext_custom_perks = undefined;
    self.whos_who_saved_ext_custom_perks = undefined;

    if(getdvar("mapname") == "zm_prison" && isDefined(self.lives))
        self setclientfieldtoplayer("player_lives", self.lives);

    self.has_whos_who = false;
    self.can_buy_whos_who = true;
    self.has_fighters_fizz = false;
    self.can_buy_fighters_fizz = true;
    self.has_tombstone = false;

    if(!isDefined(self.tactiquilla_active_speed_scale))
    {
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);
    }

    self disableinvulnerability();
    self.fighters_fizz_restoring = false;
    self.tombstone_solo_active = false;
    level.no_end_game_check = undefined;
    self notify("tombstone_solo_finished");
    self iprintlnbold("^2Tombstone Soda Activated! All perks preserved!");
}

tombstone_coop_watcher()
{
    self endon("disconnect");
    self notify("tombstone_coop_watcher_singleton");
    self endon("tombstone_coop_watcher_singleton");

    for(;;)
    {
        self waittill("player_downed");

        if(self is_solo_lobby())
            continue;

        if(!is_true(self.has_tombstone) && !isDefined(self.tombstone_coop_pending_stash))
            continue;

        snap = isDefined(self.tombstone_coop_pending_stash) ? self.tombstone_coop_pending_stash : (isDefined(self.pre_down_tombstone_snapshot) ? self.pre_down_tombstone_snapshot : self capture_tombstone_snapshot(true));

        outcome = self waittill_any_return("player_revived", "bled_out", "death");

        if(outcome == "player_revived")
        {
            self.tombstone_coop_pending_stash = undefined;
            continue;
        }

        self.has_tombstone = false;
        self.can_buy_tombstone = false;
        self.tombstone_coop_pending_stash = undefined;

        stash_origin = self.origin;
        if(!maps\mp\zombies\_zm_utility::check_point_in_enabled_zone(stash_origin, 1, getentarray("player_volume", "script_noteworthy")) || self maps\mp\zombies\_zm::in_kill_brush())
        {
            safe = self get_safe_respawn_point();
            stash_origin = safe.origin;
        }

        level thread tombstone_spawn_coop_stash(self, snap, stash_origin, self.angles);
        return;
    }
}

tombstone_spawn_coop_stash(owner, snap, v_origin, v_angles)
{
    if(!isDefined(owner) || !isDefined(snap))
        return;

    if(isDefined(owner.tombstone_coop_stash_ent))
    {
        owner.tombstone_coop_stash_ent notify("tombstone_force_cleanup");
        if(isDefined(owner.tombstone_coop_stash_ent.icon))
            owner.tombstone_coop_stash_ent.icon delete();
        owner.tombstone_coop_stash_ent delete();
    }

    stash_ent = spawn("script_model", v_origin + (0, 0, 40));
    stash_ent.angles = isDefined(v_angles) ? v_angles : (0, 0, 0);
    stash_ent setmodel("tag_origin");
    stash_ent setinvisibletoall();
    stash_ent setvisibletoplayer(owner);

    model_name = is_true(level.zombiemode_using_tombstone_perk) ? "ch_tombstone1" : "zombie_skull";
    icon = spawn("script_model", v_origin + (0, 0, 40));
    icon.angles = stash_ent.angles;
    icon setmodel(model_name);
    icon linkto(stash_ent);
    icon setinvisibletoall();
    icon setvisibletoplayer(owner);
    stash_ent.icon = icon;
    stash_ent.snap = snap;

    owner.tombstone_coop_stash_ent = stash_ent;

    wait_network_frame();
    if(isDefined(stash_ent) && isDefined(owner))
    {
        playfxontag(level._effect["powerup_on"], stash_ent, "tag_origin");
        owner iprintln("^5[Tombstone]^7 Your personal stash has been dropped!");
        stash_ent thread tombstone_stash_wobble();
        level thread tombstone_stash_round_and_pickup_loop(owner, stash_ent);
    }
    else
    {
        if(isDefined(icon)) icon delete();
        if(isDefined(stash_ent)) stash_ent delete();
    }
}

tombstone_stash_wobble()
{
    self endon("death");
    self endon("tombstone_force_cleanup");

    while(isDefined(self))
    {
        self rotateyaw(360, 3);
        wait 2.9;
    }
}

tombstone_stash_cleanup(owner, stash_ent)
{
    if(isDefined(stash_ent))
    {
        stash_ent notify("tombstone_force_cleanup");
        if(isDefined(stash_ent.icon))
            stash_ent.icon delete();
        stash_ent delete();
    }
    if(isDefined(owner))
        owner.tombstone_coop_stash_ent = undefined;
}

tombstone_stash_round_and_pickup_loop(owner, stash_ent)
{
    stash_ent endon("tombstone_force_cleanup");

    while(isDefined(owner) && isDefined(stash_ent) && (owner.sessionstate == "spectator" || !isAlive(owner)))
    {
        wait 0.25;
    }

    if(!isDefined(owner) || !isDefined(stash_ent))
    {
        tombstone_stash_cleanup(owner, stash_ent);
        return;
    }

    respawn_round = level.round_number;
    owner iprintln("^5[Tombstone]^7 Collect your stash! Timer starts on Round " + (respawn_round + 1) + " (60s)!");

    countdown_started = false;
    countdown_remaining = 60.0;
    blink_ticks = 0;

    while(isDefined(owner) && isDefined(stash_ent))
    {
        if(!countdown_started)
        {
            if(level.round_number > respawn_round)
            {
                countdown_started = true;
                countdown_remaining = 60.0;
                owner iprintlnbold("^3[Tombstone]^7 Next round started! ^160 seconds^7 to collect your stash!");
            }
        }
        else
        {
            countdown_remaining -= 0.1;
            if(countdown_remaining <= 10.0)
            {
                blink_ticks++;
                if(isDefined(stash_ent.icon))
                {
                    if(blink_ticks % 2)
                        stash_ent.icon ghost();
                    else
                    {
                        stash_ent.icon show();
                        stash_ent.icon setinvisibletoall();
                        stash_ent.icon setvisibletoplayer(owner);
                    }
                }
            }
            if(countdown_remaining <= 0.0)
            {
                owner iprintln("^1[Tombstone]^7 Your Tombstone stash expired!");
                tombstone_stash_cleanup(owner, stash_ent);
                return;
            }
        }

        if(isAlive(owner) && owner.sessionstate != "spectator" && !owner maps\mp\zombies\_zm_laststand::player_is_in_laststand() && !is_true(owner.afterlife) && !is_true(owner.is_zombie))
        {
            if(distance(owner.origin, stash_ent.origin) < 64)
            {
                playfx(level._effect["powerup_grabbed"], stash_ent.origin);
                owner playsoundtoplayer("zmb_perks_packa_ready", owner);
                snap = stash_ent.snap;
                tombstone_stash_cleanup(owner, stash_ent);
                owner thread tombstone_collect_coop_stash(snap);
                return;
            }
        }

        wait 0.1;
    }

    tombstone_stash_cleanup(owner, stash_ent);
}

tombstone_collect_coop_stash(snap)
{
    self endon("disconnect");
    self endon("death");

    if(!isDefined(snap))
        return;

    self restore_perks_from_snapshot(snap, true, false);
    wait_network_frame();
    self restore_weapons_from_snapshot(snap);

    if(!isDefined(self.tactiquilla_active_speed_scale))
    {
        expected_scale = (isDefined(self.multi_staminup_counter) && self.multi_staminup_counter > 1) ? (1.0 + (0.10 * self.multi_staminup_counter)) : 1.0;
        self setmovespeedscale(expected_scale);
    }
    self iprintlnbold("^2Tombstone Stash Collected! Weapons & Perks Restored!");
}

// =========================================================================
// Multi-Pack-a-Punch Weapon Scaling System
// =========================================================================

multi_pap_get_weapon_key(weap)
{
    if(!isDefined(weap) || weap == "" || weap == "none")
        return "none";

    w = self maps\mp\zombies\_zm_weapons::switch_from_alt_weapon(weap);
    w = tolower(w);
    w = maps\mp\zombies\_zm_weapons::get_base_name(w);
    return w;
}

is_weapon_pap_eligible_for_multi(weap)
{
    if(!isDefined(weap) || weap == "" || weap == "none")
        return false;
    if(maps\mp\zombies\_zm_utility::is_zombie_perk_bottle(weap) || is_offhand_weapon(weap) || is_placeable_mine(weap) || is_equipment(weap))
        return false;
    if(maps\mp\zombies\_zm_utility::is_melee_weapon(weap) && !issubstr(tolower(weap), "knife_ballistic"))
        return false;

    w = tolower(weap);
    return (self maps\mp\zombies\_zm_weapons::is_weapon_upgraded(w) || issubstr(w, "_upgraded"));
}

get_weapon_pap_level(weap)
{
    if(!self is_weapon_pap_eligible_for_multi(weap))
        return 0;

    key = self multi_pap_get_weapon_key(weap);
    if(!isDefined(self.multi_pap_levels))
        self.multi_pap_levels = [];

    if(!isDefined(self.multi_pap_levels[key]) || self.multi_pap_levels[key] < 1)
        return 1;

    return self.multi_pap_levels[key];
}

set_weapon_pap_level(weap, lvl)
{
    key = self multi_pap_get_weapon_key(weap);
    if(key == "none")
        return;
    if(!isDefined(self.multi_pap_levels))
        self.multi_pap_levels = [];
    self.multi_pap_levels[key] = lvl;
}

get_active_powered_pap_trigger()
{
    pap_trigs = getentarray("specialty_weapupgrade", "script_noteworthy");
    if(!isDefined(pap_trigs) || pap_trigs.size == 0)
        pap_trigs = getentarray("zombie_vending_upgrade", "targetname");
    if(!isDefined(pap_trigs))
        return undefined;

    for(i = 0; i < pap_trigs.size; i++)
    {
        t = pap_trigs[i];
        if(!isDefined(t))
            continue;
        if(distance(self.origin, t.origin) > 90)
            continue;
        if(!t maps\mp\zombies\_zm_power::pap_is_on())
            continue;
        if(getdvar("mapname") == "zm_tomb" && !flag("all_zones_captured"))
            continue;
        return t;
    }
    return undefined;
}

update_multi_pap_huds(show_prompt, prompt_text, cur_pap_lvl)
{
    if(show_prompt)
    {
        if(!isDefined(self.multi_pap_prompt_hud))
        {
            hud = newclienthudelem(self);
            hud.alignx = "center";
            hud.aligny = "middle";
            hud.horzalign = "center";
            hud.vertalign = "middle";
            hud.font = "default";
            hud.y = 115;
            hud.foreground = true;
            hud.fontscale = 1.25;
            hud.hidewhendead = true;
            hud.hidewheninmenu = true;
            hud.color = (1, 0.9, 0.3);
            self.multi_pap_prompt_hud = hud;
        }
        self.multi_pap_prompt_hud settext(prompt_text);
        self.multi_pap_prompt_hud.alpha = 1;
    }
    else if(isDefined(self.multi_pap_prompt_hud))
    {
        self.multi_pap_prompt_hud.alpha = 0;
    }

    if(isDefined(cur_pap_lvl) && cur_pap_lvl >= 1)
    {
        if(!isDefined(self.multi_pap_lvl_hud))
        {
            bhud = newclienthudelem(self);
            bhud.alignx = "right";
            bhud.aligny = "bottom";
            bhud.horzalign = "user_right";
            bhud.vertalign = "user_bottom";
            bhud.x = -25;
            bhud.y = -62;
            bhud.font = "default";
            bhud.fontscale = 1.3;
            bhud.color = (0.4, 0.85, 1.0);
            bhud.foreground = true;
            bhud.hidewhendead = true;
            bhud.hidewheninmenu = true;
            self.multi_pap_lvl_hud = bhud;
        }
        x_pos = -25;
        if(isDefined(self.bandolier_hud) && self.bandolier_hud.alpha > 0 && isDefined(self.bandolier_last_stash) && self.bandolier_last_stash > 0)
        {
            stash_str = "" + self.bandolier_last_stash;
            x_pos = -25 - ((stash_str.size + 3) * 8) - 10;
        }
        self.multi_pap_lvl_hud.x = x_pos;
        self.multi_pap_lvl_hud.y = -62;

        txt = "^5[Lv." + cur_pap_lvl + "]^7";
        if(!isDefined(self.multi_pap_last_badge) || self.multi_pap_last_badge != txt)
        {
            self.multi_pap_last_badge = txt;
            self.multi_pap_lvl_hud settext(txt);
        }
        self.multi_pap_lvl_hud.alpha = 1;
    }
    else if(isDefined(self.multi_pap_lvl_hud))
    {
        self.multi_pap_lvl_hud.alpha = 0;
    }
}

monitor_multi_pap_machine()
{
    self endon("disconnect");
    self endon("death");
    self notify("multi_pap_monitor_singleton");
    self endon("multi_pap_monitor_singleton");

    last_pap_time = 0;

    for(;;)
    {
        if(!isAlive(self) || self.sessionstate == "spectator" || self maps\mp\zombies\_zm_laststand::player_is_in_laststand() || is_true(self.afterlife) || is_true(self.is_purchasing))
        {
            self update_multi_pap_huds(false, "", 0);
            wait 0.15;
            continue;
        }

        cur_weap = self getCurrentWeapon();
        pap_lvl = self get_weapon_pap_level(cur_weap);
        pap_trig = undefined;
        can_use_pap = !flag("pack_machine_in_use") && !is_true(level.pap_moving) && !self isswitchingweapons() && !is_true(self.machine_is_in_use) && !(isDefined(self.is_drinking) && self.is_drinking > 0) && !self isthrowinggrenade() && self maps\mp\zombies\_zm_magicbox::can_buy_weapon();
        if(pap_lvl >= 1 && can_use_pap)
        {
            pap_trig = self get_active_powered_pap_trigger();
            if(isDefined(pap_trig) && isDefined(level.custom_pap_validation))
            {
                if(!(pap_trig [[ level.custom_pap_validation ]](self)))
                    pap_trig = undefined;
            }
        }

        if(isDefined(pap_trig) && pap_lvl >= 1)
        {
            base_cost = (isDefined(pap_trig.cost) && pap_trig.cost <= 1000) ? pap_trig.cost : 5000;
            upgrade_cost = base_cost * (pap_lvl + 1);
            next_lvl = pap_lvl + 1;
            prompt = "Press ^3[{+melee}]^7 for Multi-Pack-a-Punch Lv." + next_lvl + " (x" + next_lvl + " Dmg) ^3[Cost: " + upgrade_cost + "]";
            self update_multi_pap_huds(true, prompt, pap_lvl);

            if(self meleeButtonPressed() && (GetTime() - last_pap_time >= 500))
            {
                if(self.score >= upgrade_cost)
                {
                    last_pap_time = GetTime();
                    self perform_multi_pap_upgrade(cur_weap, upgrade_cost, next_lvl, pap_trig);
                    while(self meleeButtonPressed())
                        wait 0.05;
                }
                else
                {
                    self playsound("deny");
                    self maps\mp\zombies\_zm_audio::create_and_play_dialog("general", "perk_deny", undefined, 0);
                    while(self meleeButtonPressed())
                        wait 0.05;
                }
            }
        }
        else
        {
            self update_multi_pap_huds(false, "", pap_lvl);
        }

        wait 0.1;
    }
}

multi_pap_watch_blackout_abort(pap_trig)
{
    pap_trig endon("pap_taken");
    pap_trig endon("pap_timeout");
    pap_trig endon("pap_player_disconnected");
    pap_trig endon("multi_pap_cleanup_done");
    level waittill("Pack_A_Punch_off");
    pap_trig notify("pap_blackout");
}

multi_pap_wait_for_timeout(packa_timer, player)
{
    self endon("pap_taken");
    self endon("pap_player_disconnected");
    self endon("pap_blackout");
    timeout_s = isDefined(level.packapunch_timeout) ? level.packapunch_timeout : 15;
    wait timeout_s;
    self notify("pap_timeout");
    if(isDefined(packa_timer))
    {
        packa_timer stoploopsound(0.05);
        packa_timer playsound("zmb_perks_packa_deny");
    }
    if(isDefined(player))
    {
        player maps\mp\zombies\_zm_stats::increment_client_stat("pap_weapon_not_grabbed");
        player maps\mp\zombies\_zm_stats::increment_player_stat("pap_weapon_not_grabbed");
    }
}

multi_pap_wait_for_disconnect(player)
{
    self endon("pap_taken");
    self endon("pap_timeout");
    self endon("pap_blackout");
    while(isDefined(player))
        wait 0.1;
    self notify("pap_player_disconnected");
}

multi_pap_session_cleanup(packa_timer, pickup_trig, player)
{
    self waittill_any("pap_timeout", "pap_taken", "pap_player_disconnected", "pap_blackout");
    self notify("multi_pap_cleanup_done");
    self.current_weapon = "";
    self.upgrade_name = undefined;

    if(isDefined(pickup_trig))
        pickup_trig delete();

    if(isDefined(packa_timer))
    {
        packa_timer stoploopsound(0.05);
        packa_timer delete();
    }

    if(isDefined(self.worldgun) && isDefined(self.worldgun.worldgundw))
        self.worldgun.worldgundw delete();
    if(isDefined(self.worldgun))
        self.worldgun delete();

    if(isDefined(player) && isAlive(player))
    {
        release_wait = 0;
        while(isDefined(player) && isAlive(player) && player useButtonPressed() && release_wait < 40)
        {
            wait 0.05;
            release_wait++;
        }
        wait 0.15;
    }

    restore_cost = isDefined(self.cost) ? self.cost : 5000;
    if(isDefined(level.zombiemode_reusing_pack_a_punch) && level.zombiemode_reusing_pack_a_punch)
        self sethintstring(&"ZOMBIE_PERK_PACKAPUNCH_ATT", restore_cost);
    else
        self sethintstring(&"ZOMBIE_PERK_PACKAPUNCH", restore_cost);

    self setvisibletoall();
    self enable_trigger();
    self.pack_player = undefined;
    flag_clear("pack_machine_in_use");
}

multi_pap_wait_for_player_to_take(player, base_weap, next_lvl, packa_timer, pickup_trig)
{
    self endon("pap_timeout");
    self endon("pap_player_disconnected");
    self endon("pap_blackout");
    level endon("Pack_A_Punch_off");

    while(isDefined(pickup_trig) && isDefined(player))
    {
        if(player isTouching(pickup_trig) && player useButtonPressed())
        {
            current_weapon = player getCurrentWeapon();
            if(maps\mp\zombies\_zm_utility::is_player_valid(player) && !(isDefined(player.is_drinking) && player.is_drinking > 0) && !is_placeable_mine(current_weapon) && !is_equipment(current_weapon) && level.revive_tool != current_weapon && "none" != current_weapon)
            {
                pickup_trig delete();
                self notify("pap_taken");
                player notify("pap_taken");
                player.pap_used = 1;
                player maps\mp\zombies\_zm_stats::increment_client_stat("pap_weapon_grabbed");
                player maps\mp\zombies\_zm_stats::increment_player_stat("pap_weapon_grabbed");
                player thread maps\mp\zombies\_zm_utility::do_player_general_vox("general", "pap_arm", 15, 100);

                if(isDefined(packa_timer))
                    packa_timer stoploopsound(0.05);

                weapon_limit = player custom_get_player_weapon_limit(player);
                player maps\mp\zombies\_zm_weapons::take_fallback_weapon();
                if(player hasweapon(base_weap))
                    player takeweapon(base_weap);
                primaries = player getweaponslistprimaries();

                if(isDefined(primaries) && primaries.size >= weapon_limit)
                    player maps\mp\zombies\_zm_weapons::weapon_give(base_weap);
                else
                    player giveweapon(base_weap, 0, player maps\mp\zombies\_zm_weapons::get_pack_a_punch_weapon_options(base_weap));

                player switchtoweapon(base_weap);
                player set_weapon_pap_level(base_weap, next_lvl);

                clip_sz = weaponclipsize(base_weap);
                if(isDefined(clip_sz) && clip_sz > 0)
                    player setweaponammoclip(base_weap, clip_sz);

                max_stock = player bandolier_get_vanilla_stock(base_weap);
                if(isDefined(max_stock) && max_stock > 0)
                {
                    player setweaponammostock(base_weap, max_stock);
                    if(player getweaponammostock(base_weap) < max_stock)
                        player GiveMaxAmmo(base_weap);
                }

                if(is_true(player.has_bandolier_bandit) && !player bandolier_skip_weapon(base_weap))
                {
                    stash_max = player bandolier_get_stash_max(base_weap);
                    if(stash_max > 0)
                    {
                        if(!isDefined(player.bandolier_stash))
                            player.bandolier_stash = [];
                        player.bandolier_stash[base_weap] = stash_max;
                    }
                    if(isDefined(player.bandolier_prev_stock))
                        player.bandolier_prev_stock[base_weap] = player getweaponammostock(base_weap);
                }

                player playsound("zmb_perks_packa_ready");
                player iprintlnbold("^5Multi-Pack-a-Punch Level " + next_lvl + "! ^3Weapon Damage: x" + next_lvl + "!");
                return;
            }
        }
        wait 0.05;
    }
}

perform_multi_pap_upgrade(weap, cost, next_lvl, pap_trig)
{
    self.is_purchasing = true;
    self.machine_is_in_use = true;
    self update_multi_pap_huds(false, "", 0);

    base_weap = self maps\mp\zombies\_zm_weapons::switch_from_alt_weapon(weap);
    perk_machine = undefined;
    if(isDefined(pap_trig))
    {
        perk_machine = isDefined(pap_trig.perk_machine) ? pap_trig.perk_machine : (isDefined(pap_trig.target) ? getent(pap_trig.target, "targetname") : undefined);
        if(!isDefined(pap_trig.perk_machine) && isDefined(perk_machine))
            pap_trig.perk_machine = perk_machine;
    }

    has_pap_anim = isDefined(pap_trig) && isDefined(perk_machine) && isDefined(level.machine_assets) && isDefined(level.machine_assets["packapunch"]) && isDefined(level.machine_assets["packapunch"].weapon);
    if(has_pap_anim)
    {
        trig_origin = pap_trig.origin;
        pap_trig.pack_player = self;
        flag_set("pack_machine_in_use");
        self maps\mp\_demo::bookmark("zm_player_use_packapunch", gettime(), self);
        self maps\mp\zombies\_zm_stats::increment_client_stat("use_pap");
        self maps\mp\zombies\_zm_stats::increment_player_stat("use_pap");

        self maps\mp\zombies\_zm_score::minus_to_player_score(cost, 1);
        level notify("spent_points", self, cost);
        playsoundatposition("evt_bottle_dispense", trig_origin);
        pap_trig thread maps\mp\zombies\_zm_audio::play_jingle_or_stinger("mus_perks_packa_sting");
        self maps\mp\zombies\_zm_audio::create_and_play_dialog("weapon_pickup", "upgrade_wait");
        pap_trig setinvisibletoall();
        pap_trig disable_trigger();
        self thread maps\mp\zombies\_zm_utility::do_player_general_vox("general", "pap_wait", 10, 100);

        packa_timer = spawn("script_origin", trig_origin);
        pickup_trig = spawn("trigger_radius", trig_origin, 1, 75, 100);
        pickup_trig setcursorhint("HINT_NOICON");
        pickup_trig sethintstring("");
        pickup_trig setinvisibletoall();

        pap_trig thread maps\mp\zombies\_zm_perks::destroy_weapon_in_blackout(self);
        pap_trig thread maps\mp\zombies\_zm_perks::destroy_weapon_on_disconnect(self);
        pap_trig thread multi_pap_watch_blackout_abort(pap_trig);
        pap_trig thread multi_pap_session_cleanup(packa_timer, pickup_trig, self);

        self thread maps\mp\zombies\_zm_perks::do_knuckle_crack();
        pap_trig.current_weapon = base_weap;
        worldgun_res = self timeslip_third_person_weapon_upgrade(base_weap, base_weap, undefined, perk_machine, pap_trig);

        self.machine_is_in_use = false;
        self.is_purchasing = false;

        if(!isDefined(worldgun_res) || !flag("pack_machine_in_use"))
            return;

        if(isDefined(pickup_trig))
        {
            pickup_trig sethintstring("Hold ^3[{+activate}]^7 for Upgraded Weapon");
            pickup_trig setvisibletoplayer(self);
        }
        if(isDefined(packa_timer))
            packa_timer playloopsound("zmb_perks_packa_ticktock");

        pap_trig thread multi_pap_wait_for_player_to_take(self, base_weap, next_lvl, packa_timer, pickup_trig);
        pap_trig thread multi_pap_wait_for_timeout(packa_timer, self);
        pap_trig thread multi_pap_wait_for_disconnect(self);
        return;
    }

    self playsound("zmb_cha_ching");
    self maps\mp\zombies\_zm_score::minus_to_player_score(cost, 1);
    level notify("spent_points", self, cost);
    self playsound("zmb_perks_packa_upgrade");
    if(isDefined(pap_trig))
        playfx(level._effect["powerup_grabbed"], pap_trig.origin + (0, 0, 30));

    wait_t = 0.8;
    if(is_true(self.has_timeslip))
        wait_t = (isDefined(self.timeslip_level) && self.timeslip_level >= 2) ? 0.15 : 0.4;
    wait wait_t;

    if(isAlive(self) && self hasweapon(base_weap))
    {
        self set_weapon_pap_level(base_weap, next_lvl);
        clip_sz = weaponclipsize(base_weap);
        if(isDefined(clip_sz) && clip_sz > 0)
            self setweaponammoclip(base_weap, clip_sz);

        max_stock = self bandolier_get_vanilla_stock(base_weap);
        if(isDefined(max_stock) && max_stock > 0)
        {
            self setweaponammostock(base_weap, max_stock);
            if(self getweaponammostock(base_weap) < max_stock)
                self GiveMaxAmmo(base_weap);
        }

        if(is_true(self.has_bandolier_bandit) && !self bandolier_skip_weapon(base_weap))
        {
            stash_max = self bandolier_get_stash_max(base_weap);
            if(stash_max > 0)
            {
                if(!isDefined(self.bandolier_stash))
                    self.bandolier_stash = [];
                self.bandolier_stash[base_weap] = stash_max;
            }
            if(isDefined(self.bandolier_prev_stock))
                self.bandolier_prev_stock[base_weap] = self getweaponammostock(base_weap);
        }

        self playsound("zmb_perks_packa_ready");
        self iprintlnbold("^5Multi-Pack-a-Punch Level " + next_lvl + "! ^3Weapon Damage: x" + next_lvl + "!");
    }

    self.machine_is_in_use = false;
    self.is_purchasing = false;
}
