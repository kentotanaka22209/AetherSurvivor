import SpriteKit
import UIKit

private extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

private final class EnemyEntity {
    let id = UUID()
    let kind: EnemyKind
    let node: SKShapeNode
    var hpBarBG: SKShapeNode?
    var hpBarFill: SKShapeNode?
    var hp: Double
    let maxHP: Double
    var speed: CGFloat
    let damage: Double
    let expValue: Int
    let coinValue: Int
    let radius: CGFloat
    var shootCooldown: TimeInterval
    var hitFlashTimer: TimeInterval = 0
    var slowTimer: TimeInterval = 0
    var baseColor: UIColor

    init(
        kind: EnemyKind,
        node: SKShapeNode,
        hp: Double,
        speed: CGFloat,
        damage: Double,
        baseColor: UIColor
    ) {
        self.kind = kind
        self.node = node
        self.hp = hp
        self.maxHP = hp
        self.speed = speed
        self.damage = damage
        self.expValue = kind.expValue
        self.coinValue = kind.coinValue
        self.radius = kind.radius
        self.shootCooldown = TimeInterval.random(in: 1.5...3.0)
        self.baseColor = baseColor
    }
}

private final class ProjectileEntity {
    let node: SKShapeNode
    var velocity: CGVector
    let damage: Double
    let radius: CGFloat
    var remainingLife: TimeInterval
    var pierce: Int
    let bounces: Bool
    var hitEnemyIDs: Set<UUID> = []
    let isEnemy: Bool
    let isHoming: Bool
    let color: UIColor

    init(
        node: SKShapeNode,
        velocity: CGVector,
        damage: Double,
        radius: CGFloat,
        life: TimeInterval,
        pierce: Int = 1,
        bounces: Bool = false,
        isEnemy: Bool = false,
        isHoming: Bool = false,
        color: UIColor
    ) {
        self.node = node
        self.velocity = velocity
        self.damage = damage
        self.radius = radius
        self.remainingLife = life
        self.pierce = pierce
        self.bounces = bounces
        self.isEnemy = isEnemy
        self.isHoming = isHoming
        self.color = color
    }
}

private final class HazardZone {
    let node: SKShapeNode
    var remainingLife: TimeInterval
    var tickTimer: TimeInterval = 0
    let radius: CGFloat
    let damagePerTick: Double
    let isEvo: Bool

    init(node: SKShapeNode, life: TimeInterval, radius: CGFloat, damagePerTick: Double, isEvo: Bool) {
        self.node = node
        self.remainingLife = life
        self.radius = radius
        self.damagePerTick = damagePerTick
        self.isEvo = isEvo
    }
}

private enum PickupKind {
    case exp(Int)
    case coin(Int)
    case heal
    case magnet
    case chest
}

private final class PickupEntity {
    let node: SKNode
    let kind: PickupKind
    var magnetized: Bool = false

    init(node: SKNode, kind: PickupKind) {
        self.node = node
        self.kind = kind
    }
}

final class SurvivorScene: SKScene, SurvivorSceneDelegate {
    private let viewModel: GameSessionViewModel
    private let progress: PlayerProgressStore

    // World layers
    private let worldNode = SKNode()
    private let gridLayer = SKNode()
    private let zoneLayer = SKNode()
    private let pickupLayer = SKNode()
    private let enemyLayer = SKNode()
    private let projectileLayer = SKNode()
    private let effectLayer = SKNode()
    private let hudJoystickLayer = SKNode()

    // Player
    private var playerNode: SKNode!
    private var playerCore: SKShapeNode!
    private var playerAura: SKShapeNode!
    private var forcefieldNode: SKShapeNode?
    private var guardianContainer = SKNode()
    private var guardianBlades: [SKShapeNode] = []

    // Joystick
    private var joystickBase: SKShapeNode?
    private var joystickKnob: SKShapeNode?
    private var joystickTouch: UITouch?
    private var joystickOrigin: CGPoint = .zero
    private var moveVector: CGVector = .zero
    private var lastFacing: CGVector = CGVector(dx: 0, dy: 1)

    // Timing & Loop
    private var lastUpdateTime: TimeInterval = 0
    private var elapsedTime: TimeInterval = 0
    private var isSimulationPaused: Bool = false
    private var isGameOver: Bool = false
    private var uiSyncTimer: TimeInterval = 0

    // Player stats (run-local)
    private var playerHP: Double = 100
    private var maxHP: Double = 100
    private var exp: Double = 0
    private var expToNext: Double = 36
    private var level: Int = 1
    private var invulnTimer: TimeInterval = 0
    private var dashTimer: TimeInterval = 0
    private var dashCooldown: TimeInterval = 0
    private let dashMaxCooldown: TimeInterval = 3.2
    private var dashDir: CGVector = .zero
    private var overdriveCharge: Double = 0
    private var overdriveTimer: TimeInterval = 0
    private var combo: Int = 0
    private var maxCombo: Int = 0
    private var comboResetTimer: TimeInterval = 0
    private var shakeIntensity: CGFloat = 0

    // Progression counters
    private var kills: Int = 0
    private var bossesDefeated: Int = 0
    private var coinsEarned: Int = 0
    private var gemsEarned: Int = 0
    private var evolutionsAchieved: Int = 0
    private var waveNumber: Int = 1

    // Weapons & Passives
    private var activeWeapons: [WeaponID: Int] = [:]
    private var evolvedWeapons: Set<WeaponID> = []
    private var activePassives: [PassiveID: Int] = [:]
    private var weaponCooldowns: [WeaponID: TimeInterval] = [:]
    private var guardianAngle: CGFloat = 0
    private var forcefieldTickTimer: TimeInterval = 0

    // Spawners
    private var enemySpawnTimer: TimeInterval = 0
    private var bossSpawnTimer: TimeInterval = 45
    private var bossSpawnCount: Int = 0

    // Entities
    private var enemies: [EnemyEntity] = []
    private var projectiles: [ProjectileEntity] = []
    private var hazardZones: [HazardZone] = []
    private var pickups: [PickupEntity] = []

    // Arena config
    private let gridSpacing: CGFloat = 64
    private var gridTiles: [SKShapeNode] = []
    private var damageNumbersEnabled: Bool = true
    private var baseDamageMult: Double = 1.0
    private var baseSpeedMult: Double = 1.0
    private var baseArmor: Double = 0.0
    private var baseCoinMult: Double = 1.0
    private var baseODMult: Double = 1.0

    // Camera
    private let gameCamera = SKCameraNode()

    init(size: CGSize, viewModel: GameSessionViewModel, progress: PlayerProgressStore) {
        self.viewModel = viewModel
        self.progress = progress
        super.init(size: size)
        self.scaleMode = .resizeFill
        self.backgroundColor = UIColor(hex: viewModel.stage.bgTopHex)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        view.isMultipleTouchEnabled = true

        Task { @MainActor in
            self.baseDamageMult = self.progress.computedDamageMultiplier
            self.maxHP = self.progress.computedMaxHP
            self.playerHP = self.maxHP
            self.baseSpeedMult = self.progress.computedSpeedMultiplier
            self.baseArmor = self.progress.computedArmorReduction
            self.baseCoinMult = self.progress.computedCoinMultiplier
            self.baseODMult = self.progress.computedOverdriveGainMultiplier
            self.damageNumbersEnabled = self.progress.data.damageNumbersEnabled
            FeedbackService.shared.soundEnabled = self.progress.data.soundEnabled
            FeedbackService.shared.hapticsEnabled = self.progress.data.hapticsEnabled
            self.viewModel.sceneDelegate = self
            self.setupInitialLoadout()
            self.syncViewModel()
        }

        setupLayers()
        setupGrid()
        setupPlayer()
        setupCamera()
        setupModeRules()
    }

    private func setupLayers() {
        addChild(worldNode)
        worldNode.addChild(gridLayer)
        worldNode.addChild(zoneLayer)
        worldNode.addChild(pickupLayer)
        worldNode.addChild(enemyLayer)
        worldNode.addChild(projectileLayer)
        worldNode.addChild(effectLayer)
        gameCamera.addChild(hudJoystickLayer)
    }

    private func setupCamera() {
        addChild(gameCamera)
        camera = gameCamera
        gameCamera.position = .zero
    }

    private func setupGrid() {
        let gridColor = UIColor(hex: viewModel.stage.gridHex, alpha: 0.45)
        let span = 14
        for x in -span...span {
            let line = SKShapeNode(rectOf: CGSize(width: 1, height: CGFloat(span * 2) * gridSpacing))
            line.fillColor = gridColor
            line.strokeColor = .clear
            line.position = CGPoint(x: CGFloat(x) * gridSpacing, y: 0)
            gridLayer.addChild(line)
            gridTiles.append(line)
        }
        for y in -span...span {
            let line = SKShapeNode(rectOf: CGSize(width: CGFloat(span * 2) * gridSpacing, height: 1))
            line.fillColor = gridColor
            line.strokeColor = .clear
            line.position = CGPoint(x: 0, y: CGFloat(y) * gridSpacing)
            gridLayer.addChild(line)
            gridTiles.append(line)
        }
    }

    private func setupPlayer() {
        playerNode = SKNode()
        playerNode.position = .zero
        playerNode.zPosition = 20

        let heroColor = UIColor(hex: viewModel.hero.colorHex)

        playerAura = SKShapeNode(circleOfRadius: 24)
        playerAura.fillColor = heroColor.withAlphaComponent(0.14)
        playerAura.strokeColor = heroColor.withAlphaComponent(0.45)
        playerAura.lineWidth = 1.5
        playerNode.addChild(playerAura)

        playerCore = SKShapeNode(circleOfRadius: 13)
        playerCore.fillColor = heroColor
        playerCore.strokeColor = .white
        playerCore.lineWidth = 2.5
        playerNode.addChild(playerCore)

        let visor = SKShapeNode(rectOf: CGSize(width: 14, height: 5), cornerRadius: 2.5)
        visor.fillColor = .white
        visor.strokeColor = .clear
        visor.position = CGPoint(x: 0, y: 4)
        visor.name = "visor"
        playerNode.addChild(visor)

        playerNode.addChild(guardianContainer)
        worldNode.addChild(playerNode)
    }

    private func setupModeRules() {
        switch viewModel.mode {
        case .campaign:
            bossSpawnTimer = 55
        case .endless:
            bossSpawnTimer = 60
        case .bossRush:
            bossSpawnTimer = 6
        case .blitz:
            bossSpawnTimer = 45
        }
    }

    @MainActor
    private func setupInitialLoadout() {
        let startWeapon = viewModel.hero.startingWeapon
        activeWeapons[startWeapon] = 1
        weaponCooldowns[startWeapon] = 0.2

        if viewModel.mode == .bossRush {
            // Give player a strong head start in Boss Rush
            level = 6
            activeWeapons[startWeapon] = 3
            activeWeapons[.guardian] = 2
            activeWeapons[.lightning] = 2
            activePassives[.hiPowerBullet] = 2
            activePassives[.energyCube] = 1
            rebuildGuardianBlades()
            viewModel.showBanner("ボスラッシュ開始！連続討伐せよ")
        } else if viewModel.mode == .blitz {
            viewModel.showBanner("ブリッツ3分 • EXP 3倍！")
        } else if viewModel.mode == .endless {
            viewModel.showBanner("エンドレスモード開始")
        } else {
            viewModel.showBanner("\(viewModel.stage.name) • 生き残れ！")
        }

        if activeWeapons[.guardian] != nil {
            rebuildGuardianBlades()
        }
    }

    // MARK: - Computed Stats
    private var damageMultiplier: Double {
        let bullet = 1.0 + Double(activePassives[.hiPowerBullet] ?? 0) * 0.10
        let comboBonus = 1.0 + min(0.50, Double(combo) * 0.006)
        let odBonus = overdriveTimer > 0 ? 1.85 : 1.0
        return baseDamageMult * bullet * comboBonus * odBonus
    }

    private var cooldownScale: Double {
        let cube = pow(0.92, Double(activePassives[.energyCube] ?? 0))
        let hero = viewModel.hero.baseCooldownScale
        let od = overdriveTimer > 0 ? 0.65 : 1.0
        return max(0.32, cube * hero * od)
    }

    private var moveSpeed: CGFloat {
        let base: CGFloat = 175
        let shoes = 1.0 + Double(activePassives[.shoes] ?? 0) * 0.08
        let od = overdriveTimer > 0 ? 1.25 : 1.0
        return base * CGFloat(baseSpeedMult * shoes * od)
    }

    private var areaScale: CGFloat {
        let fuel = 1.0 + Double(activePassives[.heFuel] ?? 0) * 0.10
        let hero = viewModel.hero == .lyra ? 1.15 : 1.0
        return CGFloat(fuel * hero)
    }

    private var pickupRadius: CGFloat {
        let mag = 1.0 + Double(activePassives[.magnet] ?? 0) * 0.28
        return 76 * CGFloat(mag)
    }

    private var armorMultiplier: Double {
        let ronin = pow(0.92, Double(activePassives[.roninArmor] ?? 0))
        return max(0.35, ronin)
    }

    private var expGainMultiplier: Double {
        let scroll = 1.0 + Double(activePassives[.scroll] ?? 0) * 0.12
        let hero = viewModel.hero == .vega ? 1.15 : 1.0
        let modeMult = viewModel.mode == .blitz ? 3.0 : (viewModel.mode == .bossRush ? 1.8 : 1.0)
        return scroll * hero * modeMult
    }

    // MARK: - Touch Joystick
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isSimulationPaused, !isGameOver else { return }
        guard joystickTouch == nil, let touch = touches.first else { return }
        let loc = touch.location(in: gameCamera)
        joystickTouch = touch
        joystickOrigin = loc

        let base = SKShapeNode(circleOfRadius: 48)
        base.fillColor = UIColor.white.withAlphaComponent(0.08)
        base.strokeColor = UIColor.white.withAlphaComponent(0.28)
        base.lineWidth = 2
        base.position = loc
        base.zPosition = 500
        hudJoystickLayer.addChild(base)
        joystickBase = base

        let knob = SKShapeNode(circleOfRadius: 20)
        knob.fillColor = UIColor(hex: viewModel.hero.colorHex, alpha: 0.72)
        knob.strokeColor = .white
        knob.lineWidth = 1.5
        knob.position = loc
        knob.zPosition = 501
        hudJoystickLayer.addChild(knob)
        joystickKnob = knob
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = joystickTouch, touches.contains(touch) else { return }
        let loc = touch.location(in: gameCamera)
        let dx = loc.x - joystickOrigin.x
        let dy = loc.y - joystickOrigin.y
        let dist = hypot(dx, dy)
        let maxR: CGFloat = 42
        let clamped = min(dist, maxR)
        let nx = dist > 1 ? dx / dist : 0
        let ny = dist > 1 ? dy / dist : 0

        joystickKnob?.position = CGPoint(
            x: joystickOrigin.x + nx * clamped,
            y: joystickOrigin.y + ny * clamped
        )
        moveVector = CGVector(dx: nx * (clamped / maxR), dy: ny * (clamped / maxR))
        if dist > 4 {
            lastFacing = CGVector(dx: nx, dy: ny)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = joystickTouch, touches.contains(touch) {
            clearJoystick()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = joystickTouch, touches.contains(touch) {
            clearJoystick()
        }
    }

    private func clearJoystick() {
        joystickTouch = nil
        moveVector = .zero
        joystickBase?.removeFromParent()
        joystickKnob?.removeFromParent()
        joystickBase = nil
        joystickKnob = nil
    }

    // MARK: - Delegate Actions
    func applySkillChoice(_ choice: SkillChoice) {
        switch choice {
        case .weapon(let id, _):
            let newLvl = (activeWeapons[id] ?? 0) + 1
            activeWeapons[id] = min(5, newLvl)
            if weaponCooldowns[id] == nil {
                weaponCooldowns[id] = 0.2
            }
            if id == .guardian {
                rebuildGuardianBlades()
            } else if id == .forcefield {
                rebuildForcefieldNode()
            }
        case .passive(let id, _):
            let newLvl = (activePassives[id] ?? 0) + 1
            activePassives[id] = min(5, newLvl)
            if id == .energyDrink {
                let gain = maxHP * 0.18
                maxHP += gain
                playerHP = min(maxHP, playerHP + gain * 1.4)
            }
            if id == .heFuel {
                rebuildForcefieldNode()
                rebuildGuardianBlades()
            }
        case .evolve(let id):
            evolvedWeapons.insert(id)
            activeWeapons[id] = 5
            evolutionsAchieved += 1
            if id == .guardian {
                rebuildGuardianBlades()
            } else if id == .forcefield {
                rebuildForcefieldNode()
            }
            FeedbackService.shared.play(.evo)
            FeedbackService.shared.hapticSuccess()
            spawnShockwave(at: playerNode.position, radius: 190, color: UIColor(hex: 0xFFD93D))
            Task { @MainActor in
                self.viewModel.showBanner("★ EVO進化: \(id.evoName)！")
            }
        case .supplyHeal:
            playerHP = min(maxHP, playerHP + maxHP * 0.40)
            spawnFloatingText(text: "+\(Int(maxHP * 0.40))", at: playerNode.position, color: .systemGreen, scale: 1.2)
        case .supplyGold:
            coinsEarned += 120
            spawnFloatingText(text: "+120G", at: playerNode.position, color: .systemYellow, scale: 1.2)
        }

        isSimulationPaused = false
        syncViewModel()
    }

    func setGamePaused(_ paused: Bool) {
        isSimulationPaused = paused
        if paused {
            clearJoystick()
        }
    }

    func performDash() {
        guard !isSimulationPaused, !isGameOver, dashCooldown <= 0 else { return }
        dashCooldown = dashMaxCooldown
        dashTimer = 0.22
        invulnTimer = max(invulnTimer, 0.36)
        let dirLen = hypot(moveVector.dx, moveVector.dy)
        if dirLen > 0.1 {
            dashDir = CGVector(dx: moveVector.dx / dirLen, dy: moveVector.dy / dirLen)
        } else {
            dashDir = lastFacing
        }
        FeedbackService.shared.play(.dash)
        FeedbackService.shared.hapticMedium()
        spawnShockwave(at: playerNode.position, radius: 60, color: UIColor(hex: viewModel.hero.colorHex))
    }

    func performOverdrive() {
        guard !isSimulationPaused, !isGameOver, overdriveCharge >= 100 else { return }
        overdriveCharge = 0
        overdriveTimer = 6.0
        invulnTimer = max(invulnTimer, 1.5)
        shakeIntensity = 12
        FeedbackService.shared.play(.overdrive)
        FeedbackService.shared.hapticHeavy()

        let burstColor = UIColor(hex: viewModel.hero.colorHex)
        spawnShockwave(at: playerNode.position, radius: 340, color: burstColor)
        spawnShockwave(at: playerNode.position, radius: 220, color: .white)

        let burstDamage = 180.0 * damageMultiplier
        for enemy in enemies {
            let d = hypot(enemy.node.position.x - playerNode.position.x, enemy.node.position.y - playerNode.position.y)
            if d < 360 {
                damageEnemy(enemy, amount: burstDamage, color: burstColor)
                if viewModel.hero == .kuro {
                    enemy.slowTimer = 3.5
                }
            }
        }

        // Clear enemy bullets
        projectiles.removeAll { proj in
            if proj.isEnemy {
                proj.node.removeFromParent()
                return true
            }
            return false
        }

        Task { @MainActor in
            self.viewModel.showBanner("OVERDRIVE: \(self.viewModel.hero.overdriveName)!")
        }
    }

    func finishRunEarly() {
        endRun(victory: false)
    }

    // MARK: - Main Update Loop
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let rawDT = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        let dt = min(0.05, max(0.0, rawDT))

        guard !isSimulationPaused, !isGameOver else { return }

        elapsedTime += dt
        waveNumber = max(1, Int(elapsedTime / 25.0) + 1)

        // Check timed victory
        if viewModel.targetDuration > 0 && elapsedTime >= viewModel.targetDuration {
            if viewModel.mode == .blitz || viewModel.mode == .campaign {
                endRun(victory: true)
                return
            }
        }

        updateTimers(dt)
        updatePlayer(dt)
        updateGridFollow()
        updateSpawners(dt)
        updateWeapons(dt)
        updateProjectiles(dt)
        updateHazardZones(dt)
        updateEnemies(dt)
        updatePickups(dt)
        updateCamera(dt)

        uiSyncTimer += dt
        if uiSyncTimer >= 0.08 {
            uiSyncTimer = 0
            syncViewModel()
        }
    }

    private func updateTimers(_ dt: TimeInterval) {
        if invulnTimer > 0 { invulnTimer -= dt }
        if dashCooldown > 0 { dashCooldown = max(0, dashCooldown - dt) }
        if overdriveTimer > 0 {
            overdriveTimer = max(0, overdriveTimer - dt)
            playerAura.strokeColor = UIColor(hex: 0xFFD93D, alpha: 0.95)
            playerAura.lineWidth = 3.0
        } else {
            playerAura.strokeColor = UIColor(hex: viewModel.hero.colorHex, alpha: 0.45)
            playerAura.lineWidth = 1.5
        }
        if combo > 0 {
            comboResetTimer -= dt
            if comboResetTimer <= 0 {
                combo = 0
            }
        }
    }

    private func updatePlayer(_ dt: TimeInterval) {
        if dashTimer > 0 {
            dashTimer -= dt
            let dashSpeed: CGFloat = 620
            playerNode.position.x += dashDir.dx * dashSpeed * CGFloat(dt)
            playerNode.position.y += dashDir.dy * dashSpeed * CGFloat(dt)
            spawnAfterimage(at: playerNode.position)
        } else {
            playerNode.position.x += moveVector.dx * moveSpeed * CGFloat(dt)
            playerNode.position.y += moveVector.dy * moveSpeed * CGFloat(dt)
        }

        // Rotate visor toward facing
        if let visor = playerNode.childNode(withName: "visor") {
            visor.position = CGPoint(x: lastFacing.dx * 6, y: lastFacing.dy * 6)
            visor.zRotation = atan2(lastFacing.dy, lastFacing.dx) - .pi / 2
        }

        // Blink while invulnerable
        if invulnTimer > 0 {
            playerCore.alpha = (Int(invulnTimer * 18) % 2 == 0) ? 0.5 : 1.0
        } else {
            playerCore.alpha = 1.0
        }
    }

    private func updateGridFollow() {
        let px = floor(playerNode.position.x / gridSpacing) * gridSpacing
        let py = floor(playerNode.position.y / gridSpacing) * gridSpacing
        gridLayer.position = CGPoint(x: px, y: py)
    }

    private func updateCamera(_ dt: TimeInterval) {
        let lerp: CGFloat = min(1.0, CGFloat(dt) * 10.0)
        var targetX = gameCamera.position.x + (playerNode.position.x - gameCamera.position.x) * lerp
        var targetY = gameCamera.position.y + (playerNode.position.y - gameCamera.position.y) * lerp
        if shakeIntensity > 0.2 {
            targetX += CGFloat.random(in: -shakeIntensity...shakeIntensity)
            targetY += CGFloat.random(in: -shakeIntensity...shakeIntensity)
            shakeIntensity *= 0.86
        } else {
            shakeIntensity = 0
        }
        gameCamera.position = CGPoint(x: targetX, y: targetY)
    }

    // MARK: - Spawners
    private func updateSpawners(_ dt: TimeInterval) {
        enemySpawnTimer -= dt
        let maxEnemies = viewModel.mode == .bossRush ? 35 : 95
        if enemySpawnTimer <= 0 && enemies.count < maxEnemies {
            let densityScale = max(0.24, 0.95 - elapsedTime * 0.0045)
            enemySpawnTimer = viewModel.mode == .blitz ? densityScale * 0.72 : densityScale

            let batch = min(6, 1 + Int(elapsedTime / 35.0))
            for _ in 0..<batch {
                let kind = pickEnemyKind()
                spawnEnemy(kind)
            }
        }

        // Boss spawning
        bossSpawnTimer -= dt
        if bossSpawnTimer <= 0 {
            bossSpawnCount += 1
            if viewModel.mode == .bossRush {
                bossSpawnTimer = 28
            } else {
                bossSpawnTimer = 60
            }
            spawnEnemy(.boss)
            FeedbackService.shared.play(.bossWarning)
            FeedbackService.shared.hapticWarning()
            shakeIntensity = 8
            Task { @MainActor in
                self.viewModel.showBanner("⚠ BOSS 出現！")
            }
        }
    }

    private func pickEnemyKind() -> EnemyKind {
        let r = Int.random(in: 0..<100)
        if elapsedTime > 30 && r < 4 { return .elite }
        if elapsedTime > 15 && r < 18 { return .shooter }
        if elapsedTime > 20 && r < 34 { return .tank }
        if r < 66 { return .swarm }
        return .drone
    }

    private func spawnEnemy(_ kind: EnemyKind) {
        let angle = CGFloat.random(in: 0...(2 * .pi))
        let spawnDist: CGFloat = max(size.width, size.height) * 0.62 + 40
        let pos = CGPoint(
            x: playerNode.position.x + cos(angle) * spawnDist,
            y: playerNode.position.y + sin(angle) * spawnDist
        )

        let stageMult = viewModel.stage.enemyHPMultiplier
        let timeScale = 1.0 + elapsedTime * (viewModel.mode == .endless ? 0.022 : 0.015)
        let bossBonus = kind == .boss ? (1.0 + Double(bossSpawnCount - 1) * 0.45) : 1.0
        let hp = kind.baseHP * stageMult * timeScale * bossBonus
        let dmg = kind.baseDamage * viewModel.stage.enemyDamageMultiplier * (1.0 + elapsedTime * 0.004)
        let color: UIColor
        switch kind {
        case .drone: color = UIColor(hex: 0xFF6B6B)
        case .swarm: color = UIColor(hex: 0xFFA94D)
        case .tank: color = UIColor(hex: 0x9775FA)
        case .shooter: color = UIColor(hex: 0xFF8787)
        case .elite: color = UIColor(hex: 0xFF3366)
        case .boss: color = UIColor(hex: 0xFF1F5A)
        }

        let node: SKShapeNode
        if kind == .tank || kind == .boss {
            node = SKShapeNode(rectOf: CGSize(width: kind.radius * 1.9, height: kind.radius * 1.9), cornerRadius: kind == .boss ? 10 : 5)
        } else {
            node = SKShapeNode(circleOfRadius: kind.radius)
        }
        node.fillColor = color
        node.strokeColor = kind == .boss ? .white : color.withAlphaComponent(0.6)
        node.lineWidth = kind == .boss ? 3.5 : 1.8
        node.position = pos
        node.zPosition = kind == .boss ? 16 : 12
        enemyLayer.addChild(node)

        let entity = EnemyEntity(
            kind: kind,
            node: node,
            hp: hp,
            speed: kind.baseSpeed * CGFloat(1.0 + min(0.35, elapsedTime * 0.0012)),
            damage: dmg,
            baseColor: color
        )

        if kind == .elite {
            let bg = SKShapeNode(rectOf: CGSize(width: 44, height: 5), cornerRadius: 2)
            bg.fillColor = UIColor.black.withAlphaComponent(0.65)
            bg.strokeColor = .clear
            bg.position = CGPoint(x: 0, y: kind.radius + 9)
            node.addChild(bg)

            let fill = SKShapeNode(rectOf: CGSize(width: 42, height: 3), cornerRadius: 1.5)
            fill.fillColor = .systemPink
            fill.strokeColor = .clear
            fill.position = CGPoint(x: 0, y: kind.radius + 9)
            node.addChild(fill)
            entity.hpBarBG = bg
            entity.hpBarFill = fill
        }

        enemies.append(entity)
    }

    // MARK: - Weapons
    private func updateWeapons(_ dt: TimeInterval) {
        // Rotating guardian blades
        if let gLevel = activeWeapons[.guardian] {
            let isEvo = evolvedWeapons.contains(.guardian)
            let rotSpeed: CGFloat = isEvo ? 5.2 : (3.0 + CGFloat(gLevel) * 0.35)
            guardianAngle += rotSpeed * CGFloat(dt)
            guardianContainer.zRotation = guardianAngle

            let bladeDamage = (isEvo ? 42.0 : (14.0 + Double(gLevel) * 6.0)) * damageMultiplier
            let orbitR = (isEvo ? 92.0 : 72.0) * areaScale
            for blade in guardianBlades {
                let bladeWorld = guardianContainer.convert(blade.position, to: worldNode)
                let hitR: CGFloat = (isEvo ? 26 : 19) * areaScale
                for enemy in enemies {
                    let d = hypot(enemy.node.position.x - bladeWorld.x, enemy.node.position.y - bladeWorld.y)
                    if d < hitR + enemy.radius {
                        if enemy.hitFlashTimer <= 0.01 {
                            damageEnemy(enemy, amount: bladeDamage, color: UIColor(hex: 0x6BFFB8))
                            // Gentle knockback
                            let dx = enemy.node.position.x - playerNode.position.x
                            let dy = enemy.node.position.y - playerNode.position.y
                            let dist = max(1, hypot(dx, dy))
                            enemy.node.position.x += (dx / dist) * (orbitR * 0.08)
                            enemy.node.position.y += (dy / dist) * (orbitR * 0.08)
                        }
                    }
                }
            }
        }

        // Forcefield tick
        if let fLevel = activeWeapons[.forcefield] {
            let isEvo = evolvedWeapons.contains(.forcefield)
            forcefieldTickTimer -= dt
            if forcefieldTickTimer <= 0 {
                forcefieldTickTimer = 0.42
                let radius: CGFloat = (isEvo ? 128 : 88 + CGFloat(fLevel) * 6) * areaScale
                let dmg = (isEvo ? 26.0 : (8.0 + Double(fLevel) * 4.0)) * damageMultiplier
                for enemy in enemies {
                    let d = hypot(enemy.node.position.x - playerNode.position.x, enemy.node.position.y - playerNode.position.y)
                    if d <= radius + enemy.radius {
                        damageEnemy(enemy, amount: dmg, color: UIColor(hex: 0xA685FF))
                        enemy.slowTimer = 0.8
                    }
                }
                if isEvo {
                    playerHP = min(maxHP, playerHP + 1.4)
                }
            }
        }

        // Cooldown-based weapons
        for (weapon, lvl) in activeWeapons {
            guard weapon != .guardian && weapon != .forcefield else { continue }
            var cd = weaponCooldowns[weapon] ?? 0
            cd -= dt
            if cd <= 0 {
                let isEvo = evolvedWeapons.contains(weapon)
                switch weapon {
                case .kunai:
                    fireKunai(level: lvl, isEvo: isEvo)
                    cd = (isEvo ? 0.16 : max(0.32, 0.78 - Double(lvl) * 0.08)) * cooldownScale
                case .lightning:
                    fireLightning(level: lvl, isEvo: isEvo)
                    cd = (isEvo ? 1.15 : max(1.4, 2.55 - Double(lvl) * 0.22)) * cooldownScale
                case .drill:
                    fireDrill(level: lvl, isEvo: isEvo)
                    cd = (isEvo ? 0.85 : max(1.2, 2.2 - Double(lvl) * 0.18)) * cooldownScale
                case .molotov:
                    fireMolotov(level: lvl, isEvo: isEvo)
                    cd = (isEvo ? 1.7 : max(2.2, 3.6 - Double(lvl) * 0.24)) * cooldownScale
                default:
                    cd = 1.0
                }
            }
            weaponCooldowns[weapon] = cd
        }
    }

    private func rebuildGuardianBlades() {
        guardianContainer.removeAllChildren()
        guardianBlades.removeAll()
        guard let lvl = activeWeapons[.guardian] else { return }
        let isEvo = evolvedWeapons.contains(.guardian)
        let count = isEvo ? 6 : min(5, lvl + 1)
        let orbitR: CGFloat = (isEvo ? 92 : 72) * areaScale
        for i in 0..<count {
            let angle = (CGFloat(i) / CGFloat(count)) * 2 * .pi
            let blade = SKShapeNode(rectOf: CGSize(width: (isEvo ? 26 : 20) * areaScale, height: (isEvo ? 11 : 8) * areaScale), cornerRadius: 4)
            blade.fillColor = isEvo ? UIColor(hex: 0xFFD93D) : UIColor(hex: 0x6BFFB8)
            blade.strokeColor = .white
            blade.lineWidth = 1.4
            blade.position = CGPoint(x: cos(angle) * orbitR, y: sin(angle) * orbitR)
            blade.zRotation = angle + .pi / 2
            guardianContainer.addChild(blade)
            guardianBlades.append(blade)
        }
    }

    private func rebuildForcefieldNode() {
        forcefieldNode?.removeFromParent()
        forcefieldNode = nil
        guard let lvl = activeWeapons[.forcefield] else { return }
        let isEvo = evolvedWeapons.contains(.forcefield)
        let radius: CGFloat = (isEvo ? 128 : 88 + CGFloat(lvl) * 6) * areaScale
        let node = SKShapeNode(circleOfRadius: radius)
        node.fillColor = (isEvo ? UIColor(hex: 0xFF4D6D) : UIColor(hex: 0x8F6BFF)).withAlphaComponent(0.11)
        node.strokeColor = (isEvo ? UIColor(hex: 0xFFD93D) : UIColor(hex: 0xB09EFF)).withAlphaComponent(0.55)
        node.lineWidth = isEvo ? 2.5 : 1.5
        node.zPosition = -1
        playerNode.addChild(node)
        forcefieldNode = node
    }

    private func nearestEnemy(from point: CGPoint, maxDist: CGFloat = 520) -> EnemyEntity? {
        var best: EnemyEntity?
        var bestD = maxDist
        for enemy in enemies {
            let d = hypot(enemy.node.position.x - point.x, enemy.node.position.y - point.y)
            if d < bestD {
                bestD = d
                best = enemy
            }
        }
        return best
    }

    private func fireKunai(level: Int, isEvo: Bool) {
        let count = isEvo ? 2 : (level >= 4 ? 2 : 1)
        let dmg = (isEvo ? 30.0 : (16.0 + Double(level) * 5.0)) * damageMultiplier
        let color = isEvo ? UIColor(hex: 0xFFD93D) : UIColor(hex: 0x4FE8FF)

        for i in 0..<count {
            let target = nearestEnemy(from: playerNode.position)
            var dir = lastFacing
            if let t = target {
                let dx = t.node.position.x - playerNode.position.x
                let dy = t.node.position.y - playerNode.position.y
                let d = max(1, hypot(dx, dy))
                dir = CGVector(dx: dx / d, dy: dy / d)
            }
            let spread = count > 1 ? (CGFloat(i) - 0.5) * 0.16 : 0
            let ang = atan2(dir.dy, dir.dx) + spread
            let speed: CGFloat = isEvo ? 560 : 470
            let vel = CGVector(dx: cos(ang) * speed, dy: sin(ang) * speed)

            let node = SKShapeNode(rectOf: CGSize(width: 14 * areaScale, height: 5 * areaScale), cornerRadius: 2.5)
            node.fillColor = color
            node.strokeColor = .white
            node.lineWidth = 1
            node.position = playerNode.position
            node.zRotation = ang
            node.zPosition = 18
            projectileLayer.addChild(node)

            projectiles.append(ProjectileEntity(
                node: node,
                velocity: vel,
                damage: dmg,
                radius: 8 * areaScale,
                life: 1.5,
                pierce: isEvo ? 3 : 1,
                isHoming: isEvo,
                color: color
            ))
        }
        FeedbackService.shared.play(.shoot)
    }

    private func fireLightning(level: Int, isEvo: Bool) {
        guard !enemies.isEmpty else { return }
        let strikes = isEvo ? 4 : min(4, 1 + (level / 2))
        let dmg = (isEvo ? 95.0 : (36.0 + Double(level) * 14.0)) * damageMultiplier
        let color = isEvo ? UIColor(hex: 0x7DF9FF) : UIColor(hex: 0xFFE066)

        let shuffled = enemies.shuffled().prefix(strikes)
        for enemy in shuffled {
            let pos = enemy.node.position
            let bolt = SKShapeNode(rectOf: CGSize(width: (isEvo ? 18 : 11) * areaScale, height: 220))
            bolt.fillColor = color.withAlphaComponent(0.85)
            bolt.strokeColor = .white
            bolt.lineWidth = 1
            bolt.position = CGPoint(x: pos.x, y: pos.y + 100)
            bolt.zPosition = 35
            effectLayer.addChild(bolt)
            bolt.run(.sequence([.fadeOut(withDuration: 0.22), .removeFromParent()]))

            spawnShockwave(at: pos, radius: (isEvo ? 68 : 44) * areaScale, color: color)

            for other in enemies {
                let d = hypot(other.node.position.x - pos.x, other.node.position.y - pos.y)
                if d <= (isEvo ? 78 : 50) * areaScale {
                    damageEnemy(other, amount: dmg, color: color)
                }
            }
        }
    }

    private func fireDrill(level: Int, isEvo: Bool) {
        let count = isEvo ? 2 : (level >= 3 ? 2 : 1)
        let dmg = (isEvo ? 46.0 : (22.0 + Double(level) * 8.0)) * damageMultiplier
        let color = isEvo ? UIColor(hex: 0xFF9F1C) : UIColor(hex: 0xFF7B33)

        for _ in 0..<count {
            let ang = CGFloat.random(in: 0...(2 * .pi))
            let speed: CGFloat = isEvo ? 420 : 320
            let vel = CGVector(dx: cos(ang) * speed, dy: sin(ang) * speed)
            let node = SKShapeNode(rectOf: CGSize(width: 20 * areaScale, height: 8 * areaScale), cornerRadius: 3)
            node.fillColor = color
            node.strokeColor = .white
            node.lineWidth = 1.2
            node.position = playerNode.position
            node.zRotation = ang
            node.zPosition = 18
            projectileLayer.addChild(node)

            projectiles.append(ProjectileEntity(
                node: node,
                velocity: vel,
                damage: dmg,
                radius: 11 * areaScale,
                life: 4.5,
                pierce: 99,
                bounces: true,
                isHoming: isEvo,
                color: color
            ))
        }
    }

    private func fireMolotov(level: Int, isEvo: Bool) {
        let count = isEvo ? 3 : min(3, 1 + (level / 3))
        let radius: CGFloat = (isEvo ? 84 : 56 + CGFloat(level) * 5) * areaScale
        let dmg = (isEvo ? 30.0 : (12.0 + Double(level) * 5.0)) * damageMultiplier
        let color = isEvo ? UIColor(hex: 0x3A86FF) : UIColor(hex: 0xFF595E)

        for _ in 0..<count {
            let dist = CGFloat.random(in: 70...175)
            let ang = CGFloat.random(in: 0...(2 * .pi))
            let pos = CGPoint(
                x: playerNode.position.x + cos(ang) * dist,
                y: playerNode.position.y + sin(ang) * dist
            )

            let zone = SKShapeNode(circleOfRadius: radius)
            zone.fillColor = color.withAlphaComponent(0.28)
            zone.strokeColor = color.withAlphaComponent(0.85)
            zone.lineWidth = 2.0
            zone.position = pos
            zone.zPosition = 5
            zoneLayer.addChild(zone)

            hazardZones.append(HazardZone(node: zone, life: 4.0, radius: radius, damagePerTick: dmg, isEvo: isEvo))
        }
    }

    // MARK: - Projectiles & Zones
    private func updateProjectiles(_ dt: TimeInterval) {
        let halfW = size.width * 0.52
        let halfH = size.height * 0.52

        projectiles.removeAll { proj in
            proj.remainingLife -= dt
            if proj.remainingLife <= 0 {
                proj.node.removeFromParent()
                return true
            }

            if proj.isHoming && !proj.isEnemy, let target = nearestEnemy(from: proj.node.position, maxDist: 420) {
                let dx = target.node.position.x - proj.node.position.x
                let dy = target.node.position.y - proj.node.position.y
                let dist = max(1, hypot(dx, dy))
                let speed = hypot(proj.velocity.dx, proj.velocity.dy)
                let desiredX = (dx / dist) * speed
                let desiredY = (dy / dist) * speed
                let turn = min(1.0, CGFloat(dt) * 6.5)
                proj.velocity.dx += (desiredX - proj.velocity.dx) * turn
                proj.velocity.dy += (desiredY - proj.velocity.dy) * turn
                proj.node.zRotation = atan2(proj.velocity.dy, proj.velocity.dx)
            }

            proj.node.position.x += proj.velocity.dx * CGFloat(dt)
            proj.node.position.y += proj.velocity.dy * CGFloat(dt)

            if proj.bounces {
                let relX = proj.node.position.x - gameCamera.position.x
                let relY = proj.node.position.y - gameCamera.position.y
                if abs(relX) > halfW {
                    proj.velocity.dx *= -1
                    proj.node.zRotation = atan2(proj.velocity.dy, proj.velocity.dx)
                }
                if abs(relY) > halfH {
                    proj.velocity.dy *= -1
                    proj.node.zRotation = atan2(proj.velocity.dy, proj.velocity.dx)
                }
            }

            if proj.isEnemy {
                let d = hypot(proj.node.position.x - playerNode.position.x, proj.node.position.y - playerNode.position.y)
                if d < proj.radius + 12 {
                    damagePlayer(proj.damage)
                    proj.node.removeFromParent()
                    return true
                }
            } else {
                for enemy in enemies {
                    if proj.hitEnemyIDs.contains(enemy.id) { continue }
                    let d = hypot(enemy.node.position.x - proj.node.position.x, enemy.node.position.y - proj.node.position.y)
                    if d < proj.radius + enemy.radius {
                        proj.hitEnemyIDs.insert(enemy.id)
                        damageEnemy(enemy, amount: proj.damage, color: proj.color)
                        proj.pierce -= 1
                        if proj.pierce <= 0 {
                            proj.node.removeFromParent()
                            return true
                        }
                    }
                }
            }
            return false
        }
    }

    private func updateHazardZones(_ dt: TimeInterval) {
        hazardZones.removeAll { zone in
            zone.remainingLife -= dt
            zone.tickTimer -= dt
            if zone.tickTimer <= 0 {
                zone.tickTimer = 0.38
                for enemy in enemies {
                    let d = hypot(enemy.node.position.x - zone.node.position.x, enemy.node.position.y - zone.node.position.y)
                    if d <= zone.radius + enemy.radius {
                        damageEnemy(enemy, amount: zone.damagePerTick, color: zone.isEvo ? .cyan : .orange)
                    }
                }
            }
            if zone.remainingLife <= 0 {
                zone.node.removeFromParent()
                return true
            } else if zone.remainingLife < 0.7 {
                zone.node.alpha = CGFloat(zone.remainingLife / 0.7)
            }
            return false
        }
    }

    // MARK: - Enemies & Combat
    private func updateEnemies(_ dt: TimeInterval) {
        var activeBoss: EnemyEntity?

        for enemy in enemies {
            if enemy.hitFlashTimer > 0 {
                enemy.hitFlashTimer -= dt
                if enemy.hitFlashTimer <= 0 {
                    enemy.node.fillColor = enemy.baseColor
                }
            }
            if enemy.slowTimer > 0 {
                enemy.slowTimer -= dt
            }

            let dx = playerNode.position.x - enemy.node.position.x
            let dy = playerNode.position.y - enemy.node.position.y
            let dist = max(1, hypot(dx, dy))
            let slowMult: CGFloat = enemy.slowTimer > 0 ? 0.52 : 1.0
            let sp = enemy.speed * slowMult

            enemy.node.position.x += (dx / dist) * sp * CGFloat(dt)
            enemy.node.position.y += (dy / dist) * sp * CGFloat(dt)

            // Shooter & Boss ranged attacks
            if enemy.kind == .shooter || enemy.kind == .boss {
                enemy.shootCooldown -= dt
                if enemy.shootCooldown <= 0 {
                    enemy.shootCooldown = enemy.kind == .boss ? 1.85 : 2.6
                    let bullets = enemy.kind == .boss ? 6 : 1
                    let baseAng = atan2(dy, dx)
                    for i in 0..<bullets {
                        let offset = bullets == 1 ? 0 : (CGFloat(i) / CGFloat(bullets)) * 2 * .pi
                        let ang = baseAng + offset
                        let bNode = SKShapeNode(circleOfRadius: enemy.kind == .boss ? 7 : 5)
                        bNode.fillColor = enemy.kind == .boss ? UIColor(hex: 0xFF006E) : UIColor(hex: 0xFF9F1C)
                        bNode.strokeColor = .white
                        bNode.lineWidth = 1
                        bNode.position = enemy.node.position
                        bNode.zPosition = 17
                        projectileLayer.addChild(bNode)

                        let speed: CGFloat = enemy.kind == .boss ? 185 : 165
                        projectiles.append(ProjectileEntity(
                            node: bNode,
                            velocity: CGVector(dx: cos(ang) * speed, dy: sin(ang) * speed),
                            damage: enemy.damage * 0.8,
                            radius: 6,
                            life: 3.4,
                            isEnemy: true,
                            color: .red
                        ))
                    }
                }
            }

            // Player collision
            if dist < enemy.radius + 13 {
                damagePlayer(enemy.damage)
            }

            // Update elite HP bar
            if let fill = enemy.hpBarFill {
                let frac = max(0.01, CGFloat(enemy.hp / enemy.maxHP))
                fill.xScale = frac
            }

            if enemy.kind == .boss {
                activeBoss = enemy
            }
        }

        // Clean dead enemies
        enemies.removeAll { $0.hp <= 0 }

        Task { @MainActor in
            if let boss = activeBoss {
                self.viewModel.bossName = "OVERLORD MK-\(max(1, self.bossSpawnCount))"
                self.viewModel.bossHPFraction = max(0, boss.hp / boss.maxHP)
            } else {
                self.viewModel.bossName = nil
                self.viewModel.bossHPFraction = 0
            }
        }
    }

    private func damageEnemy(_ enemy: EnemyEntity, amount: Double, color: UIColor) {
        guard enemy.hp > 0 else { return }
        enemy.hp -= amount
        enemy.hitFlashTimer = 0.09
        enemy.node.fillColor = .white

        if damageNumbersEnabled && Int.random(in: 0..<3) == 0 {
            spawnFloatingText(text: "\(Int(amount))", at: enemy.node.position, color: color, scale: enemy.kind == .boss ? 1.1 : 0.85)
        }

        if enemy.hp <= 0 {
            handleEnemyDeath(enemy)
        }
    }

    private func handleEnemyDeath(_ enemy: EnemyEntity) {
        let pos = enemy.node.position
        enemy.node.removeFromParent()

        kills += 1
        combo += 1
        comboResetTimer = 3.2
        if combo > maxCombo { maxCombo = combo }

        let odGain = (enemy.kind == .boss ? 28.0 : (enemy.kind == .elite ? 12.0 : 2.6)) * baseODMult
        overdriveCharge = min(100, overdriveCharge + odGain)

        spawnExplosion(at: pos, color: enemy.baseColor, count: enemy.kind == .boss ? 18 : 6)

        if enemy.kind == .boss {
            bossesDefeated += 1
            gemsEarned += 25
            coinsEarned += Int(Double(enemy.coinValue) * baseCoinMult * viewModel.stage.rewardMultiplier)
            spawnPickup(.chest, at: pos)
            spawnPickup(.exp(enemy.expValue), at: CGPoint(x: pos.x + 20, y: pos.y))
            FeedbackService.shared.hapticHeavy()
            shakeIntensity = 10
        } else if enemy.kind == .elite {
            spawnPickup(.chest, at: pos)
            spawnPickup(.exp(enemy.expValue), at: CGPoint(x: pos.x - 16, y: pos.y))
            FeedbackService.shared.hapticMedium()
        } else {
            spawnPickup(.exp(enemy.expValue), at: pos)
            if Int.random(in: 0..<100) < 12 {
                spawnPickup(.coin(enemy.coinValue), at: CGPoint(x: pos.x + 8, y: pos.y))
            } else if Int.random(in: 0..<100) < 3 {
                spawnPickup(.heal, at: CGPoint(x: pos.x - 8, y: pos.y))
            } else if Int.random(in: 0..<1000) < 10 {
                spawnPickup(.magnet, at: pos)
            }
        }
    }

    private func damagePlayer(_ rawAmount: Double) {
        guard invulnTimer <= 0, !isGameOver else { return }
        let mitigated = max(2.0, (rawAmount - baseArmor) * armorMultiplier)
        playerHP = max(0, playerHP - mitigated)
        invulnTimer = 0.52
        shakeIntensity = 6
        FeedbackService.shared.play(.hit)
        FeedbackService.shared.hapticMedium()
        spawnFloatingText(text: "-\(Int(mitigated))", at: playerNode.position, color: .systemRed, scale: 1.05)

        if playerHP <= 0 {
            endRun(victory: false)
        }
    }

    // MARK: - Pickups & Level Up
    private func spawnPickup(_ kind: PickupKind, at pos: CGPoint) {
        let node: SKNode
        switch kind {
        case .exp(let val):
            let gem = SKShapeNode(rectOf: CGSize(width: val > 20 ? 10 : 7, height: val > 20 ? 10 : 7), cornerRadius: 2)
            gem.zRotation = .pi / 4
            gem.fillColor = val > 20 ? UIColor(hex: 0x00F5D4) : UIColor(hex: 0x38BDF8)
            gem.strokeColor = .white
            gem.lineWidth = 0.8
            node = gem
        case .coin:
            let c = SKShapeNode(circleOfRadius: 6)
            c.fillColor = UIColor(hex: 0xFFD93D)
            c.strokeColor = UIColor(hex: 0xF59E0B)
            c.lineWidth = 1.2
            node = c
        case .heal:
            let h = SKShapeNode(circleOfRadius: 8)
            h.fillColor = UIColor(hex: 0x22C55E)
            h.strokeColor = .white
            h.lineWidth = 1.4
            node = h
        case .magnet:
            let m = SKShapeNode(circleOfRadius: 9)
            m.fillColor = UIColor(hex: 0xA855F7)
            m.strokeColor = .white
            m.lineWidth = 1.6
            node = m
        case .chest:
            let box = SKShapeNode(rectOf: CGSize(width: 22, height: 18), cornerRadius: 4)
            box.fillColor = UIColor(hex: 0xFFD93D)
            box.strokeColor = .white
            box.lineWidth = 2.0
            node = box
        }
        node.position = pos
        node.zPosition = 8
        pickupLayer.addChild(node)
        pickups.append(PickupEntity(node: node, kind: kind))
    }

    private func updatePickups(_ dt: TimeInterval) {
        let pPos = playerNode.position
        let pR = pickupRadius

        pickups.removeAll { item in
            let dx = pPos.x - item.node.position.x
            let dy = pPos.y - item.node.position.y
            let dist = hypot(dx, dy)
            if dist < pR {
                item.magnetized = true
            }
            if item.magnetized {
                let speed: CGFloat = 460
                let nd = max(1, dist)
                item.node.position.x += (dx / nd) * speed * CGFloat(dt)
                item.node.position.y += (dy / nd) * speed * CGFloat(dt)
            }
            if dist < 22 {
                collectPickup(item.kind)
                item.node.removeFromParent()
                return true
            }
            return false
        }
    }

    private func collectPickup(_ kind: PickupKind) {
        switch kind {
        case .exp(let val):
            exp += Double(val) * expGainMultiplier
            FeedbackService.shared.play(.gem)
            if exp >= expToNext {
                triggerLevelUp(isChest: false)
            }
        case .coin(let val):
            coinsEarned += Int(Double(val) * baseCoinMult * viewModel.stage.rewardMultiplier)
            FeedbackService.shared.play(.gem)
        case .heal:
            playerHP = min(maxHP, playerHP + maxHP * 0.25)
            spawnFloatingText(text: "+\(Int(maxHP * 0.25))", at: playerNode.position, color: .systemGreen, scale: 1.0)
        case .magnet:
            for p in pickups { p.magnetized = true }
            spawnShockwave(at: playerNode.position, radius: 180, color: .systemPurple)
        case .chest:
            triggerLevelUp(isChest: true)
        }
    }

    private func triggerLevelUp(isChest: Bool) {
        if !isChest {
            exp -= expToNext
            level += 1
            expToNext = 36.0 + Double(level) * 18.0 + pow(Double(level), 1.4) * 2.5
        }
        isSimulationPaused = true
        clearJoystick()
        FeedbackService.shared.play(.levelUp)
        FeedbackService.shared.hapticSuccess()

        let choices = generateSkillChoices(prioritizeEvo: isChest)
        Task { @MainActor in
            self.viewModel.levelUpChoices = choices
            self.viewModel.isShowingLevelUp = true
        }
    }

    private func generateSkillChoices(prioritizeEvo: Bool) -> [SkillChoice] {
        var pool: [SkillChoice] = []

        // Check available EVO evolutions
        for (weapon, lvl) in activeWeapons where lvl >= 5 && !evolvedWeapons.contains(weapon) {
            if activePassives[weapon.requiredPassiveForEvo] != nil {
                pool.append(.evolve(weapon))
            }
        }

        if prioritizeEvo, let evo = pool.first {
            // Put EVO guaranteed at the front
            var result: [SkillChoice] = [evo]
            let extras = buildRegularChoicePool().shuffled().prefix(2)
            result.append(contentsOf: extras)
            return result
        }

        pool.append(contentsOf: buildRegularChoicePool().shuffled())

        var selected: [SkillChoice] = []
        var seen = Set<String>()
        for choice in pool {
            if !seen.contains(choice.id) {
                selected.append(choice)
                seen.insert(choice.id)
            }
            if selected.count == 3 { break }
        }

        if selected.isEmpty {
            return [.supplyHeal, .supplyGold]
        }
        return selected
    }

    private func buildRegularChoicePool() -> [SkillChoice] {
        var items: [SkillChoice] = []
        for w in WeaponID.allCases {
            let lvl = activeWeapons[w] ?? 0
            if lvl == 0 && activeWeapons.count < 5 {
                items.append(.weapon(w, nextLevel: 1))
            } else if lvl > 0 && lvl < 5 {
                items.append(.weapon(w, nextLevel: lvl + 1))
            }
        }
        for p in PassiveID.allCases {
            let lvl = activePassives[p] ?? 0
            if lvl == 0 && activePassives.count < 5 {
                items.append(.passive(p, nextLevel: 1))
            } else if lvl > 0 && lvl < 5 {
                items.append(.passive(p, nextLevel: lvl + 1))
            }
        }
        if items.count < 3 {
            items.append(.supplyHeal)
            items.append(.supplyGold)
        }
        return items
    }

    // MARK: - VFX
    private func spawnExplosion(at pos: CGPoint, color: UIColor, count: Int) {
        for _ in 0..<count {
            let p = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.5...5.5))
            p.fillColor = color
            p.strokeColor = .clear
            p.position = pos
            p.zPosition = 25
            effectLayer.addChild(p)
            let ang = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 18...56)
            p.run(.sequence([
                .group([
                    .moveBy(x: cos(ang) * dist, y: sin(ang) * dist, duration: 0.28),
                    .fadeOut(withDuration: 0.28),
                    .scale(to: 0.2, duration: 0.28)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func spawnShockwave(at pos: CGPoint, radius: CGFloat, color: UIColor) {
        let ring = SKShapeNode(circleOfRadius: 16)
        ring.fillColor = .clear
        ring.strokeColor = color
        ring.lineWidth = 4.0
        ring.position = pos
        ring.zPosition = 30
        effectLayer.addChild(ring)
        let scale = max(1.0, radius / 16.0)
        ring.run(.sequence([
            .group([
                .scale(to: scale, duration: 0.34),
                .fadeOut(withDuration: 0.34)
            ]),
            .removeFromParent()
        ]))
    }

    private func spawnAfterimage(at pos: CGPoint) {
        let ghost = SKShapeNode(circleOfRadius: 12)
        ghost.fillColor = UIColor(hex: viewModel.hero.colorHex, alpha: 0.35)
        ghost.strokeColor = .clear
        ghost.position = pos
        ghost.zPosition = 15
        effectLayer.addChild(ghost)
        ghost.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
    }

    private func spawnFloatingText(text: String, at pos: CGPoint, color: UIColor, scale: CGFloat) {
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = text
        lbl.fontSize = 15 * scale
        lbl.fontColor = color
        lbl.position = CGPoint(x: pos.x + CGFloat.random(in: -10...10), y: pos.y + 14)
        lbl.zPosition = 60
        effectLayer.addChild(lbl)
        lbl.run(.sequence([
            .group([
                .moveBy(x: 0, y: 26, duration: 0.48),
                .fadeOut(withDuration: 0.48)
            ]),
            .removeFromParent()
        ]))
    }

    // MARK: - Sync & Finish
    private func syncViewModel() {
        let snapHP = playerHP
        let snapMaxHP = maxHP
        let snapExp = exp
        let snapExpNext = expToNext
        let snapLevel = level
        let snapKills = kills
        let snapCoins = coinsEarned
        let snapGems = gemsEarned
        let snapTime = elapsedTime
        let snapCombo = combo
        let snapMaxCombo = maxCombo
        let snapOD = overdriveCharge
        let snapODActive = overdriveTimer > 0
        let snapDashReady = max(0, min(1.0, 1.0 - (dashCooldown / dashMaxCooldown)))
        let snapWeapons = activeWeapons
        let snapEvos = evolvedWeapons
        let snapPassives = activePassives
        let snapWave = waveNumber
        let snapBosses = bossesDefeated

        Task { @MainActor in
            self.viewModel.hp = snapHP
            self.viewModel.maxHP = snapMaxHP
            self.viewModel.exp = snapExp
            self.viewModel.expToNext = snapExpNext
            self.viewModel.level = snapLevel
            self.viewModel.kills = snapKills
            self.viewModel.coinsEarned = snapCoins
            self.viewModel.gemsEarned = snapGems
            self.viewModel.elapsedTime = snapTime
            self.viewModel.combo = snapCombo
            self.viewModel.maxCombo = snapMaxCombo
            self.viewModel.overdriveCharge = snapOD
            self.viewModel.overdriveActive = snapODActive
            self.viewModel.dashCooldownProgress = snapDashReady
            self.viewModel.activeWeapons = snapWeapons
            self.viewModel.evolvedWeapons = snapEvos
            self.viewModel.activePassives = snapPassives
            self.viewModel.waveNumber = snapWave
            self.viewModel.bossesDefeated = snapBosses
        }
    }

    private func endRun(victory: Bool) {
        guard !isGameOver else { return }
        isGameOver = true
        isSimulationPaused = true
        clearJoystick()

        let bonusCoins = victory ? Int(200 * viewModel.stage.rewardMultiplier) : 0
        let bonusGems = victory ? Int(45 * viewModel.stage.rewardMultiplier) : (kills >= 80 ? 12 : 0)

        let rawSummary = RunSummary(
            mode: viewModel.mode,
            stage: viewModel.stage,
            victory: victory,
            elapsedTime: elapsedTime,
            kills: kills,
            bossesDefeated: bossesDefeated,
            levelReached: level,
            maxCombo: maxCombo,
            evolutionsAchieved: evolutionsAchieved,
            coinsEarned: coinsEarned + bonusCoins,
            gemsEarned: gemsEarned + bonusGems,
            isNewRecord: false
        )

        Task { @MainActor in
            let recorded = self.progress.recordRun(rawSummary)
            self.viewModel.runSummary = recorded
        }
    }
}
