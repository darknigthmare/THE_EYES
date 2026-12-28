# Current Blueprint row structures

Generated from the playable rules by [the handoff test](../../game/tests/test_blueprint_tables.gd). The first column in each CSV is the row key. Omit it from the structure. Lengths use centimetres and speeds use centimetres per second. Keys and asset names are identifiers. Use an editor-owned registry for the actual class references.

## [DT_TrialRegistry](DT_TrialRegistry.csv)

Create **ST_TrialRegistryRow** for 25 rows.

| Member | Blueprint type |
| --- | --- |
| CatalogueId | Name |
| SlotId | Name |
| BlueprintAssetName | Name |

## [DT_PracticeDrills](DT_PracticeDrills.csv)

Create **ST_PracticeDrillRow** for 25 rows.

| Member | Blueprint type |
| --- | --- |
| CatalogueId | Name |
| SlotId | Name |
| DisplayOrder | Integer |
| DisplayName | String |
| LearningGoal | String |
| RulesVersion | String |

## [DT_TrialSteps](DT_TrialSteps.csv)

Create **ST_TrialStepRow** for 85 rows.

| Member | Blueprint type |
| --- | --- |
| TrialId | Name |
| StepNumber | Integer |
| Instruction | String |

## [DT_TrialPrompts](DT_TrialPrompts.csv)

Create **ST_TrialPromptRow** for 25 rows.

| Member | Blueprint type |
| --- | --- |
| Controls | String |
| Checkpoints | String |
| Goal | String |
| Action | String |
| Risk | String |
| Counter | String |

## [DT_TrialSlots](DT_TrialSlots.csv)

Create **ST_TrialSlotRow** for 3 rows.

| Member | Blueprint type |
| --- | --- |
| BayId | Name |
| FirstTrialId | Name |
| SecondTrialId | Name |
| ThirdTrialId | Name |

## [DT_Contracts](DT_Contracts.csv)

Create **ST_ContractRow** for 9 rows.

| Member | Blueprint type |
| --- | --- |
| DisplayName | String |
| NorthwestVariant | Integer |
| NortheastVariant | Integer |
| SouthVariant | Integer |
| SealCount | Integer |
| RulesVersion | String |

## [DT_TrialPools](DT_TrialPools.csv)

Create **ST_TrialPoolRow** for 33 rows.

| Member | Blueprint type |
| --- | --- |
| ContractId | Name |
| TrialId | Name |
| PoolOrder | Integer |

## [DT_ModeDefaults](DT_ModeDefaults.csv)

Create **ST_ModeDefaultRow** for 5 rows.

| Member | Blueprint type |
| --- | --- |
| DisplayName | String |
| ContractId | Name |
| FirstStage | Integer |
| SurvivorCount | Integer |
| EyeController | Name |
| DifficultyId | Name |
| HuntSeconds | Float |
| RecoveryId | Name |
| AssistId | Name |
| Temptation | Boolean |

## [DT_Campaign](DT_Campaign.csv)

Create **ST_CampaignRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| ActNumber | Integer |
| Title | String |
| BeforeText | String |
| AfterText | String |

## [DT_Records](DT_Records.csv)

Create **ST_RecordRow** for 8 rows.

| Member | Blueprint type |
| --- | --- |
| RealmId | Name |
| Side | Name |
| FloorHeightCm | Float |
| RoomTitle | String |
| ShiftSeconds | Float |
| DocumentTitle | String |
| Account | String |

## [DT_ObservatoryAnchors](DT_ObservatoryAnchors.csv)

Create **ST_ObservatoryAnchorRow** for 82 rows.

| Member | Blueprint type |
| --- | --- |
| OwnerId | Name |
| AnchorKind | Name |
| Ordinal | Integer |
| ForwardCm | Float |
| RightCm | Float |
| UpCm | Float |

## [DT_FirstTrialDefaults](DT_FirstTrialDefaults.csv)

Create **ST_FirstTrialDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| BasinCycleSeconds | Float |
| NoiseThreshold | Float |
| NoiseGraceSeconds | Float |
| BellSeconds | Float |
| EchoLeadSeconds | Float |
| EchoStepSeconds | Float |
| EchoLitSeconds | Float |
| ForgeryReachCm | Float |
| FalseBeatIndex | Integer |
| DetentCount | Integer |
| RewindWorkSeconds | Float |
| BraceSeconds | Float |
| ShadeBladeCount | Integer |
| ShadePitchCm | Float |
| ShadeWidthCm | Float |
| ShadeTravelSeconds | Float |

## [DT_RelayLevers](DT_RelayLevers.csv)

Create **ST_RelayLeverRow** for 2 rows.

| Member | Blueprint type |
| --- | --- |
| HandleIndex | Integer |
| AnchorId | Name |
| ActivationReachCm | Float |
| ActiveSeconds | Float |
| ResetSeconds | Float |
| SoundCueId | Name |

## [DT_AlternateTrialDefaults](DT_AlternateTrialDefaults.csv)

Create **ST_AlternateTrialDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| RelicPoolCount | Integer |
| VaultTargetCount | Integer |
| RitualVesselCount | Integer |
| RitualHoldSeconds | Float |
| RitualCheckpointA | Integer |
| RitualCheckpointB | Integer |
| ActorAttemptCooldownSeconds | Float |
| ClockHandCount | Integer |
| ClockPositions | Integer |
| ClockCommandCooldownSeconds | Float |

## [DT_PropertyDefaults](DT_PropertyDefaults.csv)

Create **ST_PropertyDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| RegisterSeconds | Float |
| DisplaySeconds | Float |
| StudySeconds | Float |
| InspectionSeconds | Float |
| CoverRadiusCm | Float |
| SwapWarningSeconds | Float |

## [DT_Relics](DT_Relics.csv)

Create **ST_RelicRow** for 6 rows.

| Member | Blueprint type |
| --- | --- |
| RelicIndex | Integer |
| DisplayName | String |
| Stamp | String |

## [DT_VigilDefaults](DT_VigilDefaults.csv)

Create **ST_VigilDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| RegisterSeconds | Float |
| CopySeconds | Float |
| TagSeconds | Float |
| HoldRadiusCm | Float |
| SnuffRadiusCm | Float |
| WarningSeconds | Float |
| TurnSeconds | Float |
| TrackRadiusCm | Float |
| ClothWidthCm | Float |
| ClothHeightCm | Float |
| ApproachDelay | Float |
| ProcessionSeconds | Float |
| SlowSeconds | Float |
| RegenReduction | Float |

## [DT_Vessels](DT_Vessels.csv)

Create **ST_VesselRow** for 5 rows.

| Member | Blueprint type |
| --- | --- |
| VesselIndex | Integer |
| Engraving | String |

## [DT_ClockLevers](DT_ClockLevers.csv)

Create **ST_ClockLeverRow** for 3 rows.

| Member | Blueprint type |
| --- | --- |
| LeverIndex | Integer |
| HandADelta | Integer |
| HandBDelta | Integer |
| HandCDelta | Integer |

## [DT_ClockDefaults](DT_ClockDefaults.csv)

Create **ST_ClockDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| RegisterSeconds | Float |
| PreviewSeconds | Float |
| ClutchSeconds | Float |
| AssistSeconds | Float |
| OffsetRadiusCm | Float |
| WarningSeconds | Float |
| OffsetSeconds | Float |
| LeftPlate | Integer |
| RightPlate | Integer |
| AxleCm | Float |
| PivotCm | Float |
| ThrowSeconds | Float |

## [DT_ClutchRatios](DT_ClutchRatios.csv)

Create **ST_ClutchRatioRow** for 9 rows.

| Member | Blueprint type |
| --- | --- |
| HeldHand | Integer |
| LeverIndex | Integer |
| HandADelta | Integer |
| HandBDelta | Integer |
| HandCDelta | Integer |

## [DT_ThirdTrialDefaults](DT_ThirdTrialDefaults.csv)

Create **ST_ThirdTrialDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| CellCount | Integer |
| RefugeCount | Integer |
| LampChargeMaximum | Float |
| LampDrainPerSecond | Float |
| LampRechargePerSecond | Float |
| RefugeRadiusCm | Float |
| ActionRangeCm | Float |
| AlignmentSeconds | Float |
| StringStageCount | Integer |
| RopesPerStage | Integer |
| StringCutSeconds | Float |
| SafetyCatchSeconds | Float |
| BellCount | Integer |
| PhraseCount | Integer |
| NotesPerPhrase | Integer |
| BellCooldownSeconds | Float |
| DamperCooldownSeconds | Float |
| NormalNoise | Float |
| DampedNoise | Float |
| WrongNoise | Float |
| BotObservationSeconds | Float |

## [DT_RefugeDefaults](DT_RefugeDefaults.csv)

Create **ST_RefugeDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| WarningAtSeconds | Float |
| FrostAtSeconds | Float |
| SoundAtSeconds | Float |
| WarmRate | Float |
| SharedRadiusCm | Float |
| TeamHalfAngle | Float |
| SoloHalfAngle | Float |
| FieldLampSeconds | Float |
| FieldRefillPerSecond | Float |

## [DT_RiggingDefaults](DT_RiggingDefaults.csv)

Create **ST_RiggingDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| CycleSeconds | Float |
| MarkAssistSeconds | Float |
| ShutterSeconds | Float |
| JoltWarningSeconds | Float |
| JoltLockSeconds | Float |
| CastRadiusCm | Float |
| HighCm | Float |
| LowCm | Float |
| TravelSeconds | Float |

## [DT_ChimeDefaults](DT_ChimeDefaults.csv)

Create **ST_ChimeDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| CycleSeconds | Float |
| RestSeconds | Float |
| PreviewBeatSeconds | Float |
| AlarmRepeatSeconds | Float |
| RailRangeCm | Float |
| ClearanceCm | Float |
| RailWarningSeconds | Float |
| TravelSeconds | Float |

## [DT_BellCarriages](DT_BellCarriages.csv)

Create **ST_BellCarriageRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| Ordinal | Integer |
| DisplayNumber | Integer |
| AnchorId | Name |
| EndId | Name |
| OpenSound | Name |
| FeltSound | Name |
| AxleCm | Float |
| DropCm | Float |
| RadiusCm | Float |
| SwingRadPerSec | Float |

## [DT_SquadDefaults](DT_SquadDefaults.csv)

Create **ST_SquadDefaultsRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| HumanSurvivors | Integer |
| BotSurvivors | Integer |
| BleedoutSeconds | Float |
| RescueSeconds | Float |
| RescueHealth | Float |
| ProtectionSeconds | Float |
| RescueRangeCm | Float |
| KeeperRangeCm | Float |
| KeeperHealAmount | Float |
| KeeperCooldownSeconds | Float |
| KeeperIncludesSelf | Boolean |
| KeeperSelfWinsEqualHealth | Boolean |
| RelayCombinedRateMaximum | Float |
| RecoveriesPerMember | Integer |

## [DT_Effort](DT_Effort.csv)

Create **ST_EffortRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| SprintPerSecond | Float |
| RecoveryPerSecond | Float |
| RestSeconds | Float |
| ResumeAt | Float |
| JumpCost | Float |
| ExitSeconds | Float |
| RescueSeconds | Float |
| DressSeconds | Float |

## [DT_WitnessRoster](DT_WitnessRoster.csv)

Create **ST_WitnessRow** for 8 rows.

| Member | Blueprint type |
| --- | --- |
| MenuIndex | Integer |
| DisplayName | String |
| RoleId | Name |
| Trade | String |
| WalkCmPerSecond | Float |
| SprintCmPerSecond | Float |
| Stamina | Float |
| FootstepScale | Float |
| Ability | String |
| DurationSeconds | Float |
| CooldownSeconds | Float |

## [DT_WitnessLines](DT_WitnessLines.csv)

Create **ST_WitnessLineRow** for 8 rows.

| Member | Blueprint type |
| --- | --- |
| Arrival | String |
| FirstLine | String |
| SecondLine | String |
| ThirdLine | String |
| Offer | String |
| Reveal | String |
| Success | String |
| Loss | String |

## [DT_IndexPlans](DT_IndexPlans.csv)

Create **ST_IndexPlanRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| Plan | Integer |
| NextPlan | Integer |
| LaneMask | Integer |
| Sign | String |
| ShiftSeconds | Float |
| NoticeSeconds | Float |
| TravelSeconds | Float |
| HeightCm | Float |
| ClearanceCm | Float |

## [DT_FuneralMasks](DT_FuneralMasks.csv)

Create **ST_FuneralMaskRow** for 3 rows.

| Member | Blueprint type |
| --- | --- |
| Ordinal | Integer |
| Face | Name |
| Counter | Name |
| Limits | String |
| WalkNoiseScale | Float |
| GazeGainScale | Float |
| RevealFootprints | Boolean |
| ReachCm | Float |
| CrackNoticeSeconds | Float |
| CrackedSeconds | Float |
| BiteHp | Float |

## [DT_TowBanks](DT_TowBanks.csv)

Create **ST_TowBankRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| Ordinal | Integer |
| XCm | Float |
| YCm | Float |
| ReachCm | Float |
| SlackCm | Float |
| TautCm | Float |
| OverloadCm | Float |
| ReleaseCm | Float |
| StrainSeconds | Float |
| InjuryHp | Float |
| SledCmPerSec | Float |
| ReelCmPerSec | Float |
| ReelSeconds | Float |
| SeekSeconds | Float |
| LiftSeconds | Float |
| TrayDepthCm | Float |
| TrayPeriodSeconds | Float |
| WarningSeconds | Float |
| SweepSeconds | Float |

## [DT_Weighbridge](DT_Weighbridge.csv)

Create **ST_SpanBedRow** for 9 rows.

| Member | Blueprint type |
| --- | --- |
| Bank | Integer |
| Lane | Integer |
| ForwardCm | Float |
| RightCm | Float |
| WidthCm | Float |
| LengthCm | Float |
| DropCm | Float |
| RiseSeconds | Float |
| HoldSeconds | Float |
| WindowSeconds | Float |
| WarningSeconds | Float |
| SwitchSeconds | Float |
| AimCm | Float |
| LagSeconds | Float |

## [DT_SoundGallery](DT_SoundGallery.csv)

Create **ST_AcousticScreenRow** for 9 rows.

| Member | Blueprint type |
| --- | --- |
| Bank | Integer |
| Lane | Integer |
| ForwardCm | Float |
| RightCm | Float |
| RearCm | Float |
| CheekCm | Float |
| HalfCm | Float |
| DepthCm | Float |
| HeightCm | Float |
| LatchSeconds | Float |
| WestSeconds | Float |
| EastSeconds | Float |
| NeutralSeconds | Float |
| WarningSeconds | Float |
| ShardSeconds | Float |
| RadiusCm | Float |
| WaveDamage | Float |
| ShardDamage | Float |
| WindowSeconds | Float |

## [DT_WaveSources](DT_WaveSources.csv)

Create **ST_WaveEmitterRow** for 2 rows.

| Member | Blueprint type |
| --- | --- |
| ForwardCm | Float |
| RightCm | Float |
| Side | Integer |
| ReachCm | Float |

## [DT_MirrorGallery](DT_MirrorGallery.csv)

Create **ST_MirrorFrameRow** for 9 rows.

| Member | Blueprint type |
| --- | --- |
| Bank | Integer |
| Lane | Integer |
| ForwardCm | Float |
| RightCm | Float |
| ApproachCm | Float |
| WidthCm | Float |
| LiftCm | Float |
| ClearCm | Float |
| StepCm | Float |
| TravelSeconds | Float |
| ReadingSeconds | Float |
| WarningSeconds | Float |
| DecoySeconds | Float |
| KnockSeconds | Float |
| ReachSeconds | Float |
| FadeSeconds | Float |

## [DT_EyePowers](DT_EyePowers.csv)

Create **ST_EyePowerRow** for 6 rows.

| Member | Blueprint type |
| --- | --- |
| EnergyCost | Float |
| CooldownSeconds | Float |
| RequiresLineOfSight | Boolean |

## [DT_MatchPresets](DT_MatchPresets.csv)

Create **ST_MatchPresetRow** for 3 rows.

| Member | Blueprint type |
| --- | --- |
| PreparationSeconds | Float |
| HuntSeconds | Float |
| EscapeSeconds | Float |
| EnergyMaximum | Float |
| EnergyRegenPerSecond | Float |
| MotesRequired | Integer |
| EchoLength | Integer |
| RelayWorkSeconds | Float |

## [DT_ExtendedRules](DT_ExtendedRules.csv)

Create **ST_ExtendedRulesRow** for 1 rows.

| Member | Blueprint type |
| --- | --- |
| PreparationSeconds | Float |
| EscapeSeconds | Float |
| CommandRecovery | Float |
| RageRefill | Float |
| RageExtraPerSecond | Float |

## [DT_Hazards](DT_Hazards.csv)

Create **ST_HazardRow** for 10 rows.

| Member | Blueprint type |
| --- | --- |
| CatalogueId | Name |
| DisplayName | String |
| Counter | String |
| SoundId | Name |
| BaseDamage | Float |
| WarningSeconds | Float |
| ActiveSeconds | Float |
| CoolingSeconds | Float |

## [DT_Summons](DT_Summons.csv)

Create **ST_SummonRow** for 5 rows.

| Member | Blueprint type |
| --- | --- |
| CatalogueId | Name |
| SelectionOrder | Integer |
| DisplayName | String |
| Counter | String |
| RadiusCm | Float |
| SpeedCmPerSecond | Float |

## [DT_FieldItems](DT_FieldItems.csv)

Create **ST_FieldItemRow** for 12 rows.

| Member | Blueprint type |
| --- | --- |
| CatalogueId | Name |
| DisplayName | String |
| SlotId | Name |
| Instructions | String |

## [DT_Signals](DT_Signals.csv)

Create **ST_SignalRow** for 7 rows.

| Member | Blueprint type |
| --- | --- |
| SelectionOrder | Integer |
| Caption | String |
| SquadOrder | Name |

## [DT_Controls](DT_Controls.csv)

Create **ST_ControlRow** for 43 rows.

| Member | Blueprint type |
| --- | --- |
| ActionLabel | String |
| ContextMask | Integer |
| DefaultKey | Name |
| DefaultPad | Name |
| MappingId | Name |
| Trigger | Name |

## [DT_SoundCues](DT_SoundCues.csv)

Create **ST_SoundCueRow** for 143 rows.

| Member | Blueprint type |
| --- | --- |
| SourceFile | String |
| Voices | Integer |
| DebounceMs | Integer |
| DistanceCm | Float |
| Foreground | Boolean |
| Caption | String |

## [DT_Weather](DT_Weather.csv)

Create **ST_WeatherRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| Level | Integer |
| OrbitSeconds | Float |
| FrontSeconds | Float |
| CloudBaseCm | Float |
| VolumeSteps | Integer |
| DropsPerWell | Integer |

## [DT_RenderProfiles](DT_RenderProfiles.csv)

Create **ST_RenderProfileRow** for 4 rows.

| Member | Blueprint type |
| --- | --- |
| Level | Integer |
| DefaultScalePercent | Integer |
| ShadowAtlas | Integer |
| MeshErrorPx | Float |
| ActorBias | Float |
| PlanarPixels | Integer |
| PlanarRate | Float |
| PlanarDistanceCm | Float |
| MotionTaps | Integer |
| Glow | Boolean |
| ScreenGI | Boolean |
| DistanceGI | Boolean |
| FieldCellCm | Float |
| Cascades | Integer |
