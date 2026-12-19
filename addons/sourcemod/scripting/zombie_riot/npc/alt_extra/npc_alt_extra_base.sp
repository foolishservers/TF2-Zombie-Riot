#pragma semicolon 1
#pragma newdecls required

#define ALT_EXTRA_BODY_YAW_UNTWIST_SPEED   60.0
#define ALT_EXTRA_BODY_YAW_TRACK_SPEED     120.0
#define ALT_EXTRA_BODY_PITCH_TRACK_SPEED   90.0

#define ALT_EXTRA_BODY_TURN_SPEED          90.0

#define TF2_BODY_YAW_LIMIT          44.9
#define TF2_BODY_TURN_START         45.0
#define TF2_BODY_GAZE_LIMIT         45.1
#define TF2_BODY_TURN_STOP          20.0
#define TF2_BODY_SETTLE_EPSILON     0.1
#define ALT_EXTRA_LOS_GRACE_TIME    0.35

static const char g_RobotHeavy_MeleeHitSounds[][] = {
	"weapons/metal_gloves_hit_flesh1.wav",
	"weapons/metal_gloves_hit_flesh2.wav",
	"weapons/metal_gloves_hit_flesh3.wav",
	"weapons/metal_gloves_hit_flesh4.wav",
};

static const char g_RobotHeavy_MeleeAttackSounds[][] = {
	"weapons/boxing_gloves_swing1.wav",
	"weapons/boxing_gloves_swing2.wav",
	"weapons/boxing_gloves_swing4.wav",
};

static const char g_RobotHeavy_MeleeMissSounds[][] = {
	"weapons/bat_draw_swoosh1.wav",
	"weapons/bat_draw_swoosh2.wav",
};

static const char g_RocketLaucher_ShootSounds[] = ")weapons/rocket_shoot.wav";

static const char g_ExpidonsanSword_MeleeAttackSounds[][] = {
	"weapons/knife_swing.wav",
};

static const char g_ExpidonsanSword_MeleeHitSounds[][] = {
	"weapons/neon_sign_hit_01.wav",
	"weapons/neon_sign_hit_02.wav",
	"weapons/neon_sign_hit_03.wav",
	"weapons/neon_sign_hit_04.wav"
};

static const char g_DemoSword_MeleeAttackSounds[][] = {
	"weapons/demo_sword_swing1.wav",
	"weapons/demo_sword_swing2.wav",
	"weapons/demo_sword_swing3.wav",
};

static const char g_DemoSword_MeleeHitSounds[][] = {
	"weapons/blade_slice_2.wav",
	"weapons/blade_slice_3.wav",
	"weapons/blade_slice_4.wav",
};

void AltExtra_Base_MapStart()
{
	PrecacheModel("models/bots/heavy/bot_heavy.mdl");
	
	PrecacheSoundArray(g_RobotHeavy_DeathSounds);
	PrecacheSoundArray(g_RobotHeavy_HurtSounds);
	PrecacheSoundArray(g_RobotHeavy_IdleSounds);
	PrecacheSoundArray(g_RobotHeavy_IdleAlertedSounds);
	PrecacheSoundArray(g_RobotHeavy_MeleeHitSounds);
	PrecacheSoundArray(g_RobotHeavy_MeleeAttackSounds);
	PrecacheSoundArray(g_RobotHeavy_MeleeMissSounds);
	
	PrecacheSoundArray(g_RobotMedic_DeathSounds);
	PrecacheSoundArray(g_RobotMedic_HurtSounds);
	PrecacheSoundArray(g_RobotMedic_IdleSounds);
	PrecacheSoundArray(g_RobotMedic_IdleAlertedSounds);
	PrecacheSoundArray(g_RobotMedic_RageSounds);
	
	PrecacheSoundArray(g_RobotSoldier_DeathSounds);
	PrecacheSoundArray(g_RobotSoldier_HurtSounds);
	PrecacheSoundArray(g_RobotSoldier_IdleSounds);
	PrecacheSoundArray(g_RobotSoldier_IdleAlertedSounds);
	
	PrecacheSoundArray(g_RobotSoldier_Giant_HurtSounds);
	
	PrecacheSoundArray(g_RobotDemo_DeathSounds);
	PrecacheSoundArray(g_RobotDemo_HurtSounds);
	PrecacheSoundArray(g_RobotDemo_IdleAlertedSounds);
	PrecacheSoundArray(g_RobotDemo_AngerSounds);
	PrecacheSoundArray(g_RobotDemo_LaughSounds);
	
	PrecacheSound(g_RocketLaucher_ShootSounds);
	
	PrecacheSoundArray(g_ExpidonsanSword_MeleeAttackSounds);
	PrecacheSoundArray(g_ExpidonsanSword_MeleeHitSounds);
	
	PrecacheSoundArray(g_DemoSword_MeleeAttackSounds);
	PrecacheSoundArray(g_DemoSword_MeleeHitSounds);
}

methodmap AltExtra_Base < CClotBody {
	public void PlayRobotHeavyMeleeAttackSound() {
		EmitSoundToAll(g_RobotHeavy_MeleeAttackSounds[GetRandomInt(0, sizeof(g_RobotHeavy_MeleeAttackSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(80, 85));
	}
	
	public void PlayRobotHeavyMeleeHitSound() {
		EmitSoundToAll(g_RobotHeavy_MeleeHitSounds[GetRandomInt(0, sizeof(g_RobotHeavy_MeleeHitSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(80, 85));
	}

	public void PlayRobotHeavyMeleeMissSound() {
		EmitSoundToAll(g_RobotHeavy_MeleeMissSounds[GetRandomInt(0, sizeof(g_RobotHeavy_MeleeMissSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(80, 85));
	}
	
	public void PlayRocketLauncherShootSound() {
		EmitSoundToAll(g_RocketLaucher_ShootSounds, this.index, SNDCHAN_AUTO, BOSS_ZOMBIE_SOUNDLEVEL, _, BOSS_ZOMBIE_VOLUME);
	}
	
	public void PlayExpidonsanSwordMeleeAttackSounds() {
		EmitSoundToAll(g_ExpidonsanSword_MeleeAttackSounds[GetRandomInt(0, sizeof(g_ExpidonsanSword_MeleeAttackSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(80, 85));
	}
	
	public void PlayExpidonsanSwordMeleeHitSounds() {
		EmitSoundToAll(g_ExpidonsanSword_MeleeHitSounds[GetRandomInt(0, sizeof(g_ExpidonsanSword_MeleeHitSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(80, 85));
	}
	
	public void PlayDemoSwordMeleeAttackSounds() {
		EmitSoundToAll(g_DemoSword_MeleeAttackSounds[GetRandomInt(0, sizeof(g_DemoSword_MeleeAttackSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME);
	}
	
	public void PlayDemoSwordMeleeHitSounds() {
		EmitSoundToAll(g_DemoSword_MeleeHitSounds[GetRandomInt(0, sizeof(g_DemoSword_MeleeHitSounds) - 1)], this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME);
	}
	
	public void ModifyBodyPitch(float vecMe[3], float vecTarget[3]) {
		int iPitch = this.LookupPoseParameter("body_pitch");
		if (iPitch < 0)
			return;
		
		//Body pitch
		float v[3], ang[3];
		SubtractVectors(vecMe, vecTarget, v); 
		NormalizeVector(v, v);
		GetVectorAngles(v, ang);
		
		float flAimPitch = clamp(UTIL_AngleNormalize(ang[0]), -45.0, 90.0);
		float flPitch = this.GetPoseParameter(iPitch);						
		this.SetPoseParameter(iPitch, MyApproachAngle(flAimPitch, flPitch, 10.0 * this.GetYawRateScale()));
	}
	
	public void GetBonePositionSimple(int entity, const char[] name, float origin[3], float angles[3]) {
		int iBone = SDKCall_LookupBone(entity, name);
		if (iBone != -1) {
			SDKCall_GetBonePosition(entity, iBone, origin, angles);
		}
	}
	
	public int FireRocketCustom(float vecTarget[3], float rocket_damage, float rocket_speed, const char[] rocket_model = "", float model_scale = 1.0, int flags = 0, bool overrideSpawn = false, const float vecSpawnOverride[3] = NULL_VECTOR, int inflictor = INVALID_ENT_REFERENCE) {
		float vecStart[3];
		if (overrideSpawn) {
			vecStart = vecSpawnOverride;
		}
		else {
			GetAbsOrigin(this.index, vecStart);
			vecStart[2] += 54.0;
		}
		
		float vecForward[3], vecAngles[3];
		MakeVectorFromPoints(vecStart, vecTarget, vecAngles);
		GetVectorAngles(vecAngles, vecAngles);
		
		float speed = rocket_speed;
		
		Rogue_Paradox_ProjectileSpeed(this.index, speed);
		
		vecForward[0] = Cosine(DegToRad(vecAngles[0])) * Cosine(DegToRad(vecAngles[1])) * speed;
		vecForward[1] = Cosine(DegToRad(vecAngles[0])) * Sine(DegToRad(vecAngles[1])) * speed;
		vecForward[2] = Sine(DegToRad(vecAngles[0])) * -speed;
		
		int entity = CreateEntityByName("tf_projectile_rocket");
		if (IsValidEntity(entity)) {
			fl_Extra_Damage[entity] = fl_Extra_Damage[this.index];
			h_ArrowInflictorRef[entity] = inflictor < 1 ? INVALID_ENT_REFERENCE : EntIndexToEntRef(inflictor);
			i_ExplosiveProjectileHexArray[entity] = flags;
			
			SetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity", this.index);
			
			SetEntDataFloat(entity, FindSendPropInfo("CTFProjectile_Rocket", "m_iDeflected")+4, rocket_damage, true);	// Damage
			
			SetTeam(entity, GetTeam(this.index));
			SetEntPropVector(entity, Prop_Send, "m_vInitialVelocity", vecForward);
			
			TeleportEntity(entity, vecStart, vecAngles, NULL_VECTOR, true);
			DispatchSpawn(entity);
			
			if (rocket_model[0]) {
				int g_ProjectileModelRocket = PrecacheModel(rocket_model);
				for (int i; i < 4 ; i++) {
					SetEntProp(entity, Prop_Send, "m_nModelIndexOverrides", g_ProjectileModelRocket, _, i);
				}
			}
			
			if (model_scale != 1.0) {
				SetEntPropFloat(entity, Prop_Send, "m_flModelScale", model_scale);
			}
			
			TeleportEntity(entity, NULL_VECTOR, NULL_VECTOR, vecForward, true);
			
			SetEntityCollisionGroup(entity, 24); //our savior
			
			Set_Projectile_Collision(entity); //If red, set to 27
		}
		
		return entity;
	}
	
	public bool IsTargetInFiringCone(int target, float maxYawAngle = 20.0, float maxPitchAngle = 20.0) {
		float vecMe[3], vecTarget[3], vecToTarget[3];
		WorldSpaceCenter(this.index, vecMe);
		WorldSpaceCenter(target, vecTarget);
		
		SubtractVectors(vecTarget, vecMe, vecToTarget);
		NormalizeVector(vecToTarget, vecToTarget);
		
		// --- Yaw ---
		float flViewYaw = this.GetViewYaw();
		float flTargetYaw = this.UTIL_VecToYaw(vecToTarget);
		float flYawDiff = MyAngleDiff(flTargetYaw, flViewYaw);
		
		if (FloatAbs(flYawDiff) > maxYawAngle) {
			return false;
		}
		
		// --- Pitch ---
		if (this.m_iBodyPitchPoseParameter > -1) {
			float vecDir[3], vecAng[3];
			SubtractVectors(vecMe, vecTarget, vecDir);
			NormalizeVector(vecDir, vecDir);
			GetVectorAngles(vecDir, vecAng);
			
			float flCurrentPitch = this.GetPoseParameter(this.m_iBodyPitchPoseParameter);
			float flPitchDiff = MyAngleDiff(vecAng[0], flCurrentPitch);
			
			if (FloatAbs(flPitchDiff) > maxPitchAngle) {
				return false;
			}
		}
		
		return true;
	}
	
	public void RegisterBody() {
		// we muset reset to -1. because pose parameter indexes are start with 0.
		this.ResetBody();
		
		if (this.m_iBodyYawPoseParameter == -1) {
			this.m_iBodyYawPoseParameter = this.LookupPoseParameter("body_yaw");
		}
		
		if (this.m_iBodyPitchPoseParameter == -1) {
			this.m_iBodyPitchPoseParameter = this.LookupPoseParameter("body_pitch");
		}
	}
	
	public void ResetBody() {
		this.m_iBodyYawPoseParameter = -1;
		this.m_iBodyPitchPoseParameter = -1;
		this.m_iLastTrackedTarget = -1;
		this.m_flLastBodyUpdateTime = 0.0;
		this.m_flLastBodyUpkeepTime = 0.0;
		this.m_flLastTargetSeenTime = 0.0;
		
		this.m_bHeadYawValid = false;
		this.m_bBodyTurning = false;
		this.m_bBodyHandedOff = false;
		this.m_bDisableLedgeSnap = false;
	}
	
	public void SetBackWalking(bool enable) {
		this.m_bAllowBackWalking = enable;
		this.m_bDisableLedgeSnap = enable;
	}
	
	public float GetEffectiveYawRate() {
		float flYawRate = this.GetBaseNPC().flMaxYawRate;
		if (this.m_bAllowBackWalking && flYawRate <= 0.0) {
			flYawRate = (NPC_DEFAULT_YAWRATE * this.GetDebuffPercentage() * f_NpcTurnPenalty[this.index]);
		}
		return (flYawRate > 0.0) ? flYawRate : 0.0;
	}
	
	public float GetYawRateScale() {
		return this.GetEffectiveYawRate() / NPC_DEFAULT_YAWRATE;
	}
	
	public bool CanSeeTarget(int target, bool bTargetAlly = false) {
		if (!bTargetAlly && i_npcspawnprotection[this.index] > NPC_SPAWNPROT_INIT && i_npcspawnprotection[this.index] != NPC_SPAWNPROT_UNSTUCK) {
			if (!IsValidAlly(this.index, target))
				return false;
		}
		
		int traceTarget = target;
		if (!bTargetAlly && traceTarget <= MaxClients) {
			int vehicle = Vehicle_Driver(traceTarget);
			if (vehicle != -1) {
				traceTarget = vehicle;
			}
		}
		
		float vecMe[3], vecTarget[3];
		WorldSpaceCenter(this.index, vecMe);
		WorldSpaceCenter(traceTarget, vecTarget);
		
		AddEntityToTraceStuckCheck(traceTarget);
		Handle trace = TR_TraceRayFilterEx(vecMe, vecTarget, (MASK_SOLID | CONTENTS_SOLID), RayType_EndPoint, TraceRayCanSeeAllySpecific, this.index);
		RemoveEntityToTraceStuckCheck(traceTarget);
		
		bool bVisible;
		if (!TR_DidHit(trace)) {
			bVisible = true;
		}
		else {
			bVisible = (TR_GetEntityIndex(trace) == traceTarget);
		}
		
		delete trace;
		return bVisible;
	}
	
	public bool HasValidTargetInSight(float gameTime, bool bTargetAlly = false) {
		bool bValid = bTargetAlly ? IsValidAlly(this.index, this.m_iTarget) : IsValidEnemy(this.index, this.m_iTarget);
		if (!bValid) {
			this.m_iLastTrackedTarget = -1;
			return false;
		}
		
		if (this.CanSeeTarget(this.m_iTarget, bTargetAlly)) {
			this.m_iLastTrackedTarget = this.m_iTarget;
			this.m_flLastTargetSeenTime = gameTime;
			return true;
		}
		
		if (this.m_iLastTrackedTarget == this.m_iTarget && (gameTime - this.m_flLastTargetSeenTime) <= ALT_EXTRA_LOS_GRACE_TIME) {
			return true;
		}
		
		return false;
	}
	
	public float WorldYawToPose(float flWorldYaw, float flBodyYaw) {
		return -MyAngleDiff(flWorldYaw, flBodyYaw);
	}
	
	public float PoseToWorldYaw(float flPose, float flBodyYaw) {
		return UTIL_AngleNormalize(flBodyYaw - flPose);
	}
	
	public float GetBodyYaw() {
		float angRotation[3];
		GetEntPropVector(this.index, Prop_Data, "m_angRotation", angRotation);
		return angRotation[1];
	}
	
	public float GetViewYaw() {
		float flPose = 0.0;
		if (this.m_iBodyYawPoseParameter > -1) {
			flPose = this.GetPoseParameter(this.m_iBodyYawPoseParameter);
		}
		return this.PoseToWorldYaw(flPose, this.GetBodyYaw());
	}
	
	public void EnsureHeadYaw(float flBodyYaw) {
		float gameTime = GetGameTime(this.index);
		if (this.m_bHeadYawValid && this.m_flLastBodyUpkeepTime > 0.0 && (gameTime - this.m_flLastBodyUpkeepTime) <= 0.25) {
			return;
		}

		float flPose = 0.0;
		if (this.m_iBodyYawPoseParameter > -1) {
			flPose = this.GetPoseParameter(this.m_iBodyYawPoseParameter);
		}

		this.m_flHeadYawWorld = this.PoseToWorldYaw(flPose, flBodyYaw);
		this.m_bHeadYawValid = true;
	}
	
	public void UntwistBody(float flDeltaTime = 0.05) {
		this.m_bHeadYawValid = false;
		this.m_bBodyTurning = false;
		
		if (!this.m_bPathing || this.m_bBodyHandedOff) {
			return;
		}

		float flYawRateScale = this.GetYawRateScale();
		bool bSettled = true;

		if (this.m_iBodyYawPoseParameter > -1) {
			float flPose = this.GetPoseParameter(this.m_iBodyYawPoseParameter);

			if (FloatAbs(flPose) > TF2_BODY_SETTLE_EPSILON) {
				this.SetPoseParameter(
					this.m_iBodyYawPoseParameter,
					MyApproachAngle(0.0, flPose, ALT_EXTRA_BODY_YAW_UNTWIST_SPEED * flYawRateScale * flDeltaTime)
				);
				bSettled = false;
			}
		}

		if (this.m_iBodyPitchPoseParameter > -1) {
			float flPitch = this.GetPoseParameter(this.m_iBodyPitchPoseParameter);

			if (FloatAbs(flPitch) > TF2_BODY_SETTLE_EPSILON) {
				this.SetPoseParameter(
					this.m_iBodyPitchPoseParameter,
					MyApproachAngle(0.0, flPitch, ALT_EXTRA_BODY_PITCH_TRACK_SPEED * flYawRateScale * flDeltaTime)
				);
				bSettled = false;
			}
		}

		if (bSettled) {
			this.m_bBodyHandedOff = true;
		}
	}
	
	public void TurnBodyTowards(float flTargetYaw, float flDeltaTime) {
		float flYawRate = this.GetEffectiveYawRate();
		if (flYawRate <= 0.0) {
			return;
		}
		
		float angles[3];
		GetEntPropVector(this.index, Prop_Data, "m_angRotation", angles);
		angles[1] = UTIL_AngleNormalize(MyApproachAngle(flTargetYaw, angles[1], flYawRate * flDeltaTime));
		SDKCall_SetLocalAngles(this.index, angles);
	}
	
	public void UpkeepBody(float flDeltaTime = 0.05) {
		float vecMe[3], vecTarget[3];
		WorldSpaceCenter(this.index, vecMe);
		WorldSpaceCenter(this.m_iTarget, vecTarget);

		this.m_bBodyHandedOff = false;

		float flYawRateScale = this.GetYawRateScale();
		float vecDir[3], vecAng[3];
		
		if (this.m_iBodyPitchPoseParameter > -1) {
			SubtractVectors(vecMe, vecTarget, vecDir);
			NormalizeVector(vecDir, vecDir);
			GetVectorAngles(vecDir, vecAng);

			float flAimPitch = clamp(UTIL_AngleNormalize(vecAng[0]), -45.0, 90.0);
			float flPitch = this.GetPoseParameter(this.m_iBodyPitchPoseParameter);

			this.SetPoseParameter(
				this.m_iBodyPitchPoseParameter,
				MyApproachAngle(flAimPitch, flPitch, ALT_EXTRA_BODY_PITCH_TRACK_SPEED * flYawRateScale * flDeltaTime)
			);
		}
		
		float flBodyYaw = this.GetBodyYaw();
		
		SubtractVectors(vecTarget, vecMe, vecDir);
		NormalizeVector(vecDir, vecDir);
		GetVectorAngles(vecDir, vecAng);
		float flAimYawWorld = UTIL_AngleNormalize(vecAng[1]);
		
		bool bCanTurnBody = (!this.m_bPathing || this.m_bAllowBackWalking);
		
		if (this.m_iBodyYawPoseParameter > -1) {
			this.EnsureHeadYaw(flBodyYaw);
			
			float flGazeLimit = bCanTurnBody ? TF2_BODY_GAZE_LIMIT : TF2_BODY_YAW_LIMIT;
			float flCurrentPose = clamp(
				this.WorldYawToPose(this.m_flHeadYawWorld, flBodyYaw),
				-flGazeLimit, flGazeLimit
			);
			float flAimRelative = this.WorldYawToPose(flAimYawWorld, flBodyYaw);
			
			float flUnclampedNextPose = MyApproachLinear(
				flAimRelative,
				flCurrentPose,
				ALT_EXTRA_BODY_YAW_TRACK_SPEED * flYawRateScale * flDeltaTime
			);
			float flNewHeadYawWorld = this.PoseToWorldYaw(flUnclampedNextPose, flBodyYaw);
			
			if (!bCanTurnBody || (flUnclampedNextPose * flAimRelative) < 0.0) {
				this.m_bBodyTurning = false;
			}
			else if (this.m_bBodyTurning) {
				if (FloatAbs(flUnclampedNextPose) < TF2_BODY_TURN_STOP) {
					this.m_bBodyTurning = false;
				}
			}
			else if (FloatAbs(flUnclampedNextPose) > TF2_BODY_TURN_START) {
				this.m_bBodyTurning = true;
			}
			
			if (this.m_bBodyTurning && bCanTurnBody) {
				this.TurnBodyTowards(flNewHeadYawWorld, flDeltaTime);
				flBodyYaw = this.GetBodyYaw();
			}
			
			float flPoseAfterTurn = this.WorldYawToPose(flNewHeadYawWorld, flBodyYaw);
			float flPose = clamp(flPoseAfterTurn, -TF2_BODY_YAW_LIMIT, TF2_BODY_YAW_LIMIT);
			this.SetPoseParameter(this.m_iBodyYawPoseParameter, flPose);
			
			float flStoredGazePose = clamp(flPoseAfterTurn, -flGazeLimit, flGazeLimit);
			this.m_flHeadYawWorld = this.PoseToWorldYaw(flStoredGazePose, flBodyYaw);
		}
		else if (bCanTurnBody) {
			this.TurnBodyTowards(flAimYawWorld, flDeltaTime);
		}
		
		this.m_flLastBodyUpkeepTime = GetGameTime(this.index);
	}
	
	public void UpdateBody() {
		float gameTime = GetGameTime(this.index);
		float flDeltaTime = (this.m_flLastBodyUpdateTime > 0.0) ? (gameTime - this.m_flLastBodyUpdateTime) : 0.05;
		this.m_flLastBodyUpdateTime = gameTime;
		
		if (flDeltaTime > 0.25)
			this.m_bHeadYawValid = false;
		
		if (flDeltaTime <= 0.0 || flDeltaTime > 0.5)
			flDeltaTime = 0.05;
		
		if (!this.HasValidTargetInSight(gameTime)) {
			this.UntwistBody(flDeltaTime);
			return;
		}
		
		if (this.m_iBodyPitchPoseParameter < 0 && this.m_iBodyYawPoseParameter < 0)
			return;
		
		this.UpkeepBody(flDeltaTime);
	}

	
	public void HackMaxYawRate(bool reset) {
		if (this.m_bAllowBackWalking) {
			if (reset) {
				this.GetBaseNPC().flMaxYawRate = 0.0;
			}
			else {
				this.GetBaseNPC().flMaxYawRate = (NPC_DEFAULT_YAWRATE * this.GetDebuffPercentage() * f_NpcTurnPenalty[this.index]);
			}
		}
	}
	
	property int m_iBodyYawPoseParameter {
		public get()			{ return this.GetProp(Prop_Data, "m_iBodyYawPoseParameter"); }
		public set(int value)	{ this.SetProp(Prop_Data, "m_iBodyYawPoseParameter", value); }
	}
	
	property int m_iBodyPitchPoseParameter {
		public get()			{ return this.GetProp(Prop_Data, "m_iBodyPitchPoseParameter"); }
		public set(int value)	{ this.SetProp(Prop_Data, "m_iBodyPitchPoseParameter", value); }
	}
	
	property int m_iLastTrackedTarget {
		public get()			{ return this.GetProp(Prop_Data, "m_iLastTrackedTarget"); }
		public set(int value)	{ this.SetProp(Prop_Data, "m_iLastTrackedTarget", value); }
	}
	
	property float m_flLastBodyUpdateTime {
		public get()			{ return this.GetPropFloat(Prop_Data, "m_flLastBodyUpdateTime"); }
		public set(float value)	{ this.SetPropFloat(Prop_Data, "m_flLastBodyUpdateTime", value); }
	}
	
	property float m_flLastBodyUpkeepTime {
		public get()			{ return this.GetPropFloat(Prop_Data, "m_flLastBodyUpkeepTime"); }
		public set(float value)	{ this.SetPropFloat(Prop_Data, "m_flLastBodyUpkeepTime", value); }
	}
	
	property float m_flLastTargetSeenTime {
		public get()			{ return this.GetPropFloat(Prop_Data, "m_flLastTargetSeenTime"); }
		public set(float value)	{ this.SetPropFloat(Prop_Data, "m_flLastTargetSeenTime", value); }
	}
	
	property float m_flHeadYawWorld {
		public get()			{ return this.GetPropFloat(Prop_Data, "m_flHeadYawWorld"); }
		public set(float value)	{ this.SetPropFloat(Prop_Data, "m_flHeadYawWorld", value); }
	}
	
	property bool m_bHeadYawValid {
		public get()			{ return view_as<bool>(this.GetProp(Prop_Data, "m_bHeadYawValid")); }
		public set(bool value)	{ this.SetProp(Prop_Data, "m_bHeadYawValid", value); }
	}
	
	property bool m_bBodyTurning {
		public get()			{ return view_as<bool>(this.GetProp(Prop_Data, "m_bBodyTurning")); }
		public set(bool value)	{ this.SetProp(Prop_Data, "m_bBodyTurning", value); }
	}
	
	property bool m_bBodyHandedOff {
		public get()			{ return view_as<bool>(this.GetProp(Prop_Data, "m_bBodyHandedOff")); }
		public set(bool value)	{ this.SetProp(Prop_Data, "m_bBodyHandedOff", value); }
	}
}

/*
methodmap AltExtra_Medic_Base < AltExtra_Base {
	public void UpdateBody() {
		float gameTime = GetGameTime(this.index);
		float flDeltaTime = (this.m_flLastBodyUpdateTime > 0.0) ? (gameTime - this.m_flLastBodyUpdateTime) : 0.05;
		this.m_flLastBodyUpdateTime = gameTime;
		
		if (flDeltaTime <= 0.0 || flDeltaTime > 0.5)
			flDeltaTime = 0.05;
		
		bool bCantSeeTarget;
		if (this.Anger) {
			bCantSeeTarget = !IsValidEnemy(this.index, this.m_iTarget) || !Can_I_See_Enemy_Only(this.index, this.m_iTarget);
		}
		else {
			bCantSeeTarget = !IsValidAlly(this.index, this.m_iTarget) || (Can_I_See_Ally(this.index, this.m_iTarget) != this.m_iTarget);
		}
		
		if (bCantSeeTarget) {
			this.UntwistBody(flDeltaTime);
			return;
		}
		
		if (this.m_iBodyPitchPoseParameter < 0 && this.m_iBodyYawPoseParameter < 0)
			return;
		
		this.UpkeepBody(flDeltaTime);
	}
}
*/

public Action AltExtra_Shared_RemoveHoming(Handle timer, int ref) {
	int entity = EntRefToEntIndex(ref);
	if (IsValidEntity(entity)) {
		HomingProjectile_Deactivate(entity);
	}
	return Plugin_Stop;
}

stock float UTIL_AngleNormalize(float angle) {
	angle = Myfmodf(angle, 360.0);
	
	if (angle > 180.0)
		angle -= 360.0;
	
	if (angle < -180.0)
		angle += 360.0;
	
	return angle;
}

stock float MyApproachLinear( float target, float value, float speed )
{
	float delta = target - value;

	if (speed < 0.0)
		speed = -speed;

	if (delta > speed)
		value += speed;
	else if (delta < -speed)
		value -= speed;
	else
		value = target;

	return value;
}

stock float MyApproachAngle( float target, float value, float speed )
{
	float delta = MyAngleDiff(target, value);

    if (speed < 0.0)
        speed = -speed;

    if (delta > speed)
        value += speed;
    else if (delta < -speed)
        value -= speed;
    else
        value = target;

    return value;
}

/**
 * destAngle과 srcAngle를 입력받아 두 각도 간의 차이(diff)를 반환하는 함수.
 * 그 과정에서 fmodf 연산을 사용한다.
 * 
 * 기존 Util_AngleDiff은 fmodf를 사용하는데
 * fmodf는 C언어에서의 구현과 달리, 입력한 숫자의 부호를 유지하지 않는다.
 * 그래서 -180도 이하를 처리하는 분기가 있음에도 불구하고 실제로 작동하지 않는다.
 * 
 * 이 함수는 Myfmodf를 사용하여, 그 문제를 해결한다.
 */
stock float MyAngleDiff(float destAngle, float srcAngle) {
	float delta = Myfmodf(destAngle - srcAngle, 360.0);
	
	if (delta >= 180.0)
		delta -= 360.0;
	else if (delta <= -180.0)
		delta += 360.0;
	
	return delta;
}

stock bool CanFireProjectileAtTarget(int shooter, int target, const float vecFireOrigin[3], const float vecTargetPos[3], bool onlyTarget = false) {
	AddEntityToTraceStuckCheck(target);
	
	Handle trace = TR_TraceRayFilterEx(vecFireOrigin, vecTargetPos, MASK_SHOT, RayType_EndPoint, TraceRayCanSeeAllySpecific, shooter);
	
	RemoveEntityToTraceStuckCheck(target);
	
	bool bClear;
	if (!TR_DidHit(trace)) {
		bClear = true;
	}
	else {
		int hitEntity = TR_GetEntityIndex(trace);
		if (onlyTarget) {
			bClear = (hitEntity == target);
		}
		else {
			bClear = IsValidEnemy(shooter, hitEntity);
		}
	}
	
	delete trace;
	return bClear;
}

stock float Myfmodf(float num, float denom) {
    return num - denom * float(RoundToZero(num / denom));
}