import SwiftUI

// MARK: - Exercise Animation View
struct ExerciseAnimationView: View {
    let exerciseId: String
    @State private var isAnimating = false
    
    var body: some View {
        Group {
            if let animation = ExerciseAnimations.animation(for: exerciseId) {
                animation
                    .onAppear { isAnimating = true }
            } else {
                // Fallback: generic exercise icon
                GenericExerciseAnimation()
            }
        }
        .frame(width: 120, height: 120)
    }
}

// MARK: - Animation Library
struct ExerciseAnimations {
    static func animation(for exerciseId: String) -> AnyView? {
        switch exerciseId {
        // Bodyweight
        case "bw1": return AnyView(PushUpAnimation())
        case "bw2": return AnyView(SquatAnimation())
        case "bw3": return AnyView(PlankAnimation())
        case "bw4": return AnyView(GluteBridgeAnimation())
        case "bw5": return AnyView(PushUpAnimation()) // Wall push-up similar
        case "bw6": return AnyView(DipAnimation())
        case "bw7": return AnyView(SupermanAnimation())
        case "bw8": return AnyView(LungeAnimation())
        
        // Dumbbells
        case "db1": return AnyView(BenchPressAnimation())
        case "db2": return AnyView(RowAnimation())
        case "db3": return AnyView(GobletSquatAnimation())
        case "db4": return AnyView(ShoulderPressAnimation())
        case "db5": return AnyView(DeadliftAnimation())
        case "db6": return AnyView(BicepCurlAnimation())
        case "db7": return AnyView(TricepKickbackAnimation())
        case "db8": return AnyView(LateralRaiseAnimation())
        
        // Barbell
        case "bb1": return AnyView(SquatAnimation())
        case "bb2": return AnyView(DeadliftAnimation())
        case "bb3": return AnyView(BenchPressAnimation())
        case "bb4": return AnyView(RowAnimation())
        case "bb5": return AnyView(ShoulderPressAnimation())
        
        // Cables
        case "cb1": return AnyView(CableFlyAnimation())
        case "cb2": return AnyView(RowAnimation())
        case "cb3": return AnyView(FacePullAnimation())
        case "cb4": return AnyView(TricepPushdownAnimation())
        case "cb5": return AnyView(WoodchopAnimation())
        
        // Cardio
        case "car1": return AnyView(MarchingAnimation())
        case "car2": return AnyView(StepUpAnimation())
        case "car3": return AnyView(ShadowBoxAnimation())
        case "car4": return AnyView(JumpingJackAnimation())
        case "tread1", "tread2": return AnyView(WalkingAnimation())
        case "bike1": return AnyView(CyclingAnimation())
        case "row1": return AnyView(RowingAnimation())
        
        // Flexibility
        case "flex1": return AnyView(NeckStretchAnimation())
        case "flex2": return AnyView(ShoulderStretchAnimation())
        case "flex3": return AnyView(CatCowAnimation())
        case "flex4": return AnyView(HipFlexorAnimation())
        case "flex5": return AnyView(HamstringStretchAnimation())
        case "flex6": return AnyView(QuadStretchAnimation())
        
        default: return nil
        }
    }
}

// MARK: - Stick Figure Components
struct StickFigure: View {
    var headY: CGFloat = 20
    var bodyEndY: CGFloat = 50
    var armAngle: Double = 0
    var armY: CGFloat = 30
    var legSpread: CGFloat = 15
    var kneeAngle: Double = 0
    var torsoAngle: Double = 0
    var color: Color = .primary
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let scale: CGFloat = 1.0
            
            // Head
            let headCenter = CGPoint(x: centerX, y: headY * scale)
            context.stroke(
                Circle().path(in: CGRect(x: headCenter.x - 8, y: headCenter.y - 8, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body (torso)
            var bodyPath = Path()
            let bodyStart = CGPoint(x: centerX, y: headY * scale + 8)
            let bodyEnd = CGPoint(x: centerX + CGFloat(sin(torsoAngle * .pi / 180)) * 20, y: bodyEndY * scale)
            bodyPath.move(to: bodyStart)
            bodyPath.addLine(to: bodyEnd)
            context.stroke(bodyPath, with: .color(color), lineWidth: 2)
            
            // Arms
            let armStart = CGPoint(x: centerX, y: armY * scale)
            
            // Left arm
            var leftArm = Path()
            leftArm.move(to: armStart)
            let leftArmEnd = CGPoint(
                x: armStart.x - 20 * cos(CGFloat(armAngle) * .pi / 180),
                y: armStart.y + 20 * sin(CGFloat(armAngle) * .pi / 180)
            )
            leftArm.addLine(to: leftArmEnd)
            context.stroke(leftArm, with: .color(color), lineWidth: 2)
            
            // Right arm
            var rightArm = Path()
            rightArm.move(to: armStart)
            let rightArmEnd = CGPoint(
                x: armStart.x + 20 * cos(CGFloat(armAngle) * .pi / 180),
                y: armStart.y + 20 * sin(CGFloat(armAngle) * .pi / 180)
            )
            rightArm.addLine(to: rightArmEnd)
            context.stroke(rightArm, with: .color(color), lineWidth: 2)
            
            // Legs
            let hipY = bodyEndY * scale
            
            // Left leg
            var leftLeg = Path()
            leftLeg.move(to: CGPoint(x: centerX, y: hipY))
            let leftKnee = CGPoint(x: centerX - legSpread, y: hipY + 20)
            leftLeg.addLine(to: leftKnee)
            let leftFoot = CGPoint(
                x: leftKnee.x - 10 * sin(CGFloat(kneeAngle) * .pi / 180),
                y: leftKnee.y + 20 * cos(CGFloat(kneeAngle) * .pi / 180)
            )
            leftLeg.addLine(to: leftFoot)
            context.stroke(leftLeg, with: .color(color), lineWidth: 2)
            
            // Right leg
            var rightLeg = Path()
            rightLeg.move(to: CGPoint(x: centerX, y: hipY))
            let rightKnee = CGPoint(x: centerX + legSpread, y: hipY + 20)
            rightLeg.addLine(to: rightKnee)
            let rightFoot = CGPoint(
                x: rightKnee.x + 10 * sin(CGFloat(kneeAngle) * .pi / 180),
                y: rightKnee.y + 20 * cos(CGFloat(kneeAngle) * .pi / 180)
            )
            rightLeg.addLine(to: rightFoot)
            context.stroke(rightLeg, with: .color(color), lineWidth: 2)
        }
    }
}

// MARK: - Generic Fallback
struct GenericExerciseAnimation: View {
    @State private var scale: CGFloat = 1.0
    
    var body: some View {
        Image(systemName: "figure.strengthtraining.traditional")
            .font(.system(size: 50))
            .foregroundColor(AppTheme.accentAmber)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                    scale = 1.1
                }
            }
    }
}

// MARK: - Push-Up Animation
struct PushUpAnimation: View {
    @State private var isDown = false
    
    var body: some View {
        ZStack {
            // Ground line
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(height: 2)
                .offset(y: 40)
            
            // Stick figure in push-up position
            Canvas { context, size in
                let color = AppTheme.primaryNavy
                
                // Body horizontal, arms support
                let groundY: CGFloat = size.height / 2 + 30
                let bodyHeight: CGFloat = isDown ? 15 : 30
                
                // Head
                let headX: CGFloat = 25
                context.stroke(
                    Circle().path(in: CGRect(x: headX - 6, y: groundY - bodyHeight - 12, width: 12, height: 12)),
                    with: .color(color),
                    lineWidth: 2
                )
                
                // Body (horizontal)
                var body = Path()
                body.move(to: CGPoint(x: headX, y: groundY - bodyHeight))
                body.addLine(to: CGPoint(x: size.width - 30, y: groundY - bodyHeight))
                context.stroke(body, with: .color(color), lineWidth: 2)
                
                // Arms (vertical)
                var arms = Path()
                arms.move(to: CGPoint(x: 40, y: groundY - bodyHeight))
                arms.addLine(to: CGPoint(x: 40, y: groundY))
                context.stroke(arms, with: .color(color), lineWidth: 2)
                
                // Legs
                var legs = Path()
                legs.move(to: CGPoint(x: size.width - 30, y: groundY - bodyHeight))
                legs.addLine(to: CGPoint(x: size.width - 20, y: groundY))
                context.stroke(legs, with: .color(color), lineWidth: 2)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                isDown = true
            }
        }
    }
}

// MARK: - Squat Animation
struct SquatAnimation: View {
    @State private var squat: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            
            let headY: CGFloat = 20 + squat * 15
            let bodyEndY: CGFloat = 50 + squat * 10
            let kneeAngle: CGFloat = squat * 60
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: headY, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: headY + 16))
            body.addLine(to: CGPoint(x: centerX, y: bodyEndY))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms out front for balance
            var arms = Path()
            arms.move(to: CGPoint(x: centerX, y: headY + 25))
            arms.addLine(to: CGPoint(x: centerX - 25, y: headY + 20 + squat * 5))
            arms.move(to: CGPoint(x: centerX, y: headY + 25))
            arms.addLine(to: CGPoint(x: centerX + 25, y: headY + 20 + squat * 5))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Legs with knee bend
            let hipY = bodyEndY
            let kneeY = hipY + 20 - squat * 5
            let footY = kneeY + 20 + squat * 10
            
            var legs = Path()
            // Left leg
            legs.move(to: CGPoint(x: centerX, y: hipY))
            legs.addLine(to: CGPoint(x: centerX - 15 - squat * 5, y: kneeY))
            legs.addLine(to: CGPoint(x: centerX - 15, y: footY))
            // Right leg
            legs.move(to: CGPoint(x: centerX, y: hipY))
            legs.addLine(to: CGPoint(x: centerX + 15 + squat * 5, y: kneeY))
            legs.addLine(to: CGPoint(x: centerX + 15, y: footY))
            context.stroke(legs, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 20, y: footY + 2))
            ground.addLine(to: CGPoint(x: size.width - 20, y: footY + 2))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                squat = 1
            }
        }
    }
}

// MARK: - Plank Animation
struct PlankAnimation: View {
    @State private var pulse: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let color = AppTheme.primaryNavy
            let groundY: CGFloat = size.height / 2 + 25
            let bodyHeight: CGFloat = 25 + pulse * 3
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: 20, y: groundY - bodyHeight - 10, width: 12, height: 12)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body (horizontal plank)
            var body = Path()
            body.move(to: CGPoint(x: 26, y: groundY - bodyHeight))
            body.addLine(to: CGPoint(x: size.width - 25, y: groundY - bodyHeight))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Forearms on ground
            var arms = Path()
            arms.move(to: CGPoint(x: 35, y: groundY - bodyHeight))
            arms.addLine(to: CGPoint(x: 35, y: groundY - 5))
            arms.addLine(to: CGPoint(x: 50, y: groundY - 5))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Feet
            var feet = Path()
            feet.move(to: CGPoint(x: size.width - 25, y: groundY - bodyHeight))
            feet.addLine(to: CGPoint(x: size.width - 20, y: groundY))
            context.stroke(feet, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: groundY))
            ground.addLine(to: CGPoint(x: size.width - 10, y: groundY))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
            
            // Core engagement indicator
            let coreX = size.width / 2
            context.fill(
                Circle().path(in: CGRect(x: coreX - 4, y: groundY - bodyHeight - 4, width: 8, height: 8)),
                with: .color(AppTheme.accentAmber.opacity(0.5 + pulse * 0.5))
            )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                pulse = 1
            }
        }
    }
}

// MARK: - Glute Bridge Animation
struct GluteBridgeAnimation: View {
    @State private var lift: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let color = AppTheme.primaryNavy
            let groundY: CGFloat = size.height / 2 + 35
            let hipLift: CGFloat = lift * 20
            
            // Head on ground
            context.stroke(
                Circle().path(in: CGRect(x: 20, y: groundY - 15, width: 12, height: 12)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Upper back on ground, hips lifted
            var body = Path()
            body.move(to: CGPoint(x: 26, y: groundY - 10))
            body.addQuadCurve(
                to: CGPoint(x: 70, y: groundY - 10 - hipLift),
                control: CGPoint(x: 50, y: groundY - 10 - hipLift/2)
            )
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms flat
            var arms = Path()
            arms.move(to: CGPoint(x: 30, y: groundY - 5))
            arms.addLine(to: CGPoint(x: 15, y: groundY - 5))
            arms.move(to: CGPoint(x: 30, y: groundY - 5))
            arms.addLine(to: CGPoint(x: 45, y: groundY - 5))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Legs bent, feet on ground
            var legs = Path()
            legs.move(to: CGPoint(x: 70, y: groundY - 10 - hipLift))
            legs.addLine(to: CGPoint(x: 85, y: groundY - 25))
            legs.addLine(to: CGPoint(x: 90, y: groundY))
            context.stroke(legs, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: groundY))
            ground.addLine(to: CGPoint(x: size.width - 10, y: groundY))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                lift = 1
            }
        }
    }
}

// MARK: - Bicep Curl Animation
struct BicepCurlAnimation: View {
    @State private var curl: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 15, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: 31))
            body.addLine(to: CGPoint(x: centerX, y: 65))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Left arm (static)
            var leftArm = Path()
            leftArm.move(to: CGPoint(x: centerX, y: 40))
            leftArm.addLine(to: CGPoint(x: centerX - 15, y: 55))
            leftArm.addLine(to: CGPoint(x: centerX - 15, y: 75))
            context.stroke(leftArm, with: .color(color), lineWidth: 2)
            
            // Right arm (curling)
            let forearmAngle = curl * 130
            var rightArm = Path()
            rightArm.move(to: CGPoint(x: centerX, y: 40))
            rightArm.addLine(to: CGPoint(x: centerX + 15, y: 55))
            let forearmEndX = centerX + 15 + 20 * sin(forearmAngle * .pi / 180)
            let forearmEndY: CGFloat = 55 + 20 * cos(forearmAngle * .pi / 180)
            rightArm.addLine(to: CGPoint(x: forearmEndX, y: forearmEndY))
            context.stroke(rightArm, with: .color(color), lineWidth: 2)
            
            // Dumbbell
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: forearmEndX - 8, y: forearmEndY - 3, width: 16, height: 6)),
                with: .color(AppTheme.accentAmber)
            )
            
            // Legs
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 65))
            legs.addLine(to: CGPoint(x: centerX - 12, y: 95))
            legs.move(to: CGPoint(x: centerX, y: 65))
            legs.addLine(to: CGPoint(x: centerX + 12, y: 95))
            context.stroke(legs, with: .color(color), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                curl = 1
            }
        }
    }
}

// MARK: - Shoulder Press Animation
struct ShoulderPressAnimation: View {
    @State private var press: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            
            let armRaise = press * 40
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 20, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: 36))
            body.addLine(to: CGPoint(x: centerX, y: 70))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms pressing up
            let shoulderY: CGFloat = 42
            let elbowY: CGFloat = 50 - armRaise * 0.3
            let handY: CGFloat = 45 - armRaise
            
            var arms = Path()
            // Left arm
            arms.move(to: CGPoint(x: centerX, y: shoulderY))
            arms.addLine(to: CGPoint(x: centerX - 18, y: elbowY))
            arms.addLine(to: CGPoint(x: centerX - 15, y: handY))
            // Right arm
            arms.move(to: CGPoint(x: centerX, y: shoulderY))
            arms.addLine(to: CGPoint(x: centerX + 18, y: elbowY))
            arms.addLine(to: CGPoint(x: centerX + 15, y: handY))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Dumbbells
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: centerX - 23, y: handY - 3, width: 16, height: 6)),
                with: .color(AppTheme.accentAmber)
            )
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: centerX + 7, y: handY - 3, width: 16, height: 6)),
                with: .color(AppTheme.accentAmber)
            )
            
            // Legs
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 70))
            legs.addLine(to: CGPoint(x: centerX - 12, y: 100))
            legs.move(to: CGPoint(x: centerX, y: 70))
            legs.addLine(to: CGPoint(x: centerX + 12, y: 100))
            context.stroke(legs, with: .color(color), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                press = 1
            }
        }
    }
}

// MARK: - Row Animation
struct RowAnimation: View {
    @State private var pull: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let color = AppTheme.primaryNavy
            
            // Bent over position
            let headX: CGFloat = 35
            let headY: CGFloat = 35
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: headX - 6, y: headY - 6, width: 12, height: 12)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Torso (bent forward)
            var torso = Path()
            torso.move(to: CGPoint(x: headX, y: headY + 6))
            torso.addLine(to: CGPoint(x: 70, y: 55))
            context.stroke(torso, with: .color(color), lineWidth: 2)
            
            // Arm rowing
            let armPull = pull * 25
            var arm = Path()
            arm.move(to: CGPoint(x: 50, y: 45))
            arm.addLine(to: CGPoint(x: 45 - armPull * 0.3, y: 65 - armPull * 0.5))
            arm.addLine(to: CGPoint(x: 40, y: 80 - armPull))
            context.stroke(arm, with: .color(color), lineWidth: 2)
            
            // Dumbbell
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: 32, y: 77 - armPull, width: 16, height: 6)),
                with: .color(AppTheme.accentAmber)
            )
            
            // Legs
            var legs = Path()
            legs.move(to: CGPoint(x: 70, y: 55))
            legs.addLine(to: CGPoint(x: 75, y: 75))
            legs.addLine(to: CGPoint(x: 80, y: 95))
            legs.move(to: CGPoint(x: 70, y: 55))
            legs.addLine(to: CGPoint(x: 90, y: 70))
            legs.addLine(to: CGPoint(x: 95, y: 95))
            context.stroke(legs, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: 97))
            ground.addLine(to: CGPoint(x: size.width - 10, y: 97))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                pull = 1
            }
        }
    }
}

// MARK: - Deadlift Animation
struct DeadliftAnimation: View {
    @State private var lift: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            
            let standUp = lift * 30
            let headY: CGFloat = 45 - standUp
            let torsoAngle = (1 - lift) * 45
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8 - (1-lift)*10, y: headY, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Torso
            var torso = Path()
            let torsoStartX = centerX - (1-lift)*10
            torso.move(to: CGPoint(x: torsoStartX, y: headY + 16))
            torso.addLine(to: CGPoint(x: centerX, y: 75 - standUp * 0.3))
            context.stroke(torso, with: .color(color), lineWidth: 2)
            
            // Arms holding weight
            let handY: CGFloat = 85 - standUp * 0.8
            var arms = Path()
            arms.move(to: CGPoint(x: torsoStartX, y: headY + 25))
            arms.addLine(to: CGPoint(x: centerX - 10, y: handY))
            arms.move(to: CGPoint(x: torsoStartX, y: headY + 25))
            arms.addLine(to: CGPoint(x: centerX + 10, y: handY))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Barbell
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: centerX - 30, y: handY - 2, width: 60, height: 4)),
                with: .color(AppTheme.accentAmber)
            )
            // Plates
            context.fill(
                RoundedRectangle(cornerRadius: 1).path(in: CGRect(x: centerX - 35, y: handY - 8, width: 8, height: 16)),
                with: .color(AppTheme.accentAmber)
            )
            context.fill(
                RoundedRectangle(cornerRadius: 1).path(in: CGRect(x: centerX + 27, y: handY - 8, width: 8, height: 16)),
                with: .color(AppTheme.accentAmber)
            )
            
            // Legs
            let kneeAngle = (1 - lift) * 30
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 75 - standUp * 0.3))
            legs.addLine(to: CGPoint(x: centerX - 15, y: 85 - standUp * 0.2))
            legs.addLine(to: CGPoint(x: centerX - 12, y: 100))
            legs.move(to: CGPoint(x: centerX, y: 75 - standUp * 0.3))
            legs.addLine(to: CGPoint(x: centerX + 15, y: 85 - standUp * 0.2))
            legs.addLine(to: CGPoint(x: centerX + 12, y: 100))
            context.stroke(legs, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: 102))
            ground.addLine(to: CGPoint(x: size.width - 10, y: 102))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                lift = 1
            }
        }
    }
}

// MARK: - Lunge Animation
struct LungeAnimation: View {
    @State private var lunge: CGFloat = 0
    
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            
            let drop = lunge * 15
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 20 + drop, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Torso (upright)
            var torso = Path()
            torso.move(to: CGPoint(x: centerX, y: 36 + drop))
            torso.addLine(to: CGPoint(x: centerX, y: 60 + drop))
            context.stroke(torso, with: .color(color), lineWidth: 2)
            
            // Arms at sides
            var arms = Path()
            arms.move(to: CGPoint(x: centerX, y: 42 + drop))
            arms.addLine(to: CGPoint(x: centerX - 12, y: 60 + drop))
            arms.move(to: CGPoint(x: centerX, y: 42 + drop))
            arms.addLine(to: CGPoint(x: centerX + 12, y: 60 + drop))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Front leg (bent)
            var frontLeg = Path()
            frontLeg.move(to: CGPoint(x: centerX, y: 60 + drop))
            frontLeg.addLine(to: CGPoint(x: centerX + 20, y: 75 + drop))
            frontLeg.addLine(to: CGPoint(x: centerX + 20, y: 95))
            context.stroke(frontLeg, with: .color(color), lineWidth: 2)
            
            // Back leg (extended)
            var backLeg = Path()
            backLeg.move(to: CGPoint(x: centerX, y: 60 + drop))
            backLeg.addLine(to: CGPoint(x: centerX - 25, y: 80))
            backLeg.addLine(to: CGPoint(x: centerX - 30, y: 95))
            context.stroke(backLeg, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: 97))
            ground.addLine(to: CGPoint(x: size.width - 10, y: 97))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                lunge = 1
            }
        }
    }
}

// MARK: - Additional Animations (Simplified)

struct DipAnimation: View {
    @State private var dip: CGFloat = 0
    var body: some View {
        GenericExerciseAnimation()
    }
}

struct SupermanAnimation: View {
    @State private var lift: CGFloat = 0
    var body: some View {
        Canvas { context, size in
            let color = AppTheme.primaryNavy
            let groundY: CGFloat = size.height / 2 + 20
            let liftAmount = lift * 15
            
            // Lying face down, arms and legs lifted
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: 25, y: groundY - 15 - liftAmount, width: 12, height: 12)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: 31, y: groundY - 10))
            body.addLine(to: CGPoint(x: 90, y: groundY - 10))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms extended forward
            var arms = Path()
            arms.move(to: CGPoint(x: 35, y: groundY - 10))
            arms.addLine(to: CGPoint(x: 15, y: groundY - 15 - liftAmount))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Legs extended back
            var legs = Path()
            legs.move(to: CGPoint(x: 90, y: groundY - 10))
            legs.addLine(to: CGPoint(x: 105, y: groundY - 5 - liftAmount))
            context.stroke(legs, with: .color(color), lineWidth: 2)
            
            // Ground
            var ground = Path()
            ground.move(to: CGPoint(x: 10, y: groundY + 5))
            ground.addLine(to: CGPoint(x: size.width - 10, y: groundY + 5))
            context.stroke(ground, with: .color(Color.gray.opacity(0.5)), lineWidth: 1)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                lift = 1
            }
        }
    }
}

struct BenchPressAnimation: View {
    @State private var press: CGFloat = 0
    var body: some View {
        Canvas { context, size in
            let color = AppTheme.primaryNavy
            let benchY: CGFloat = size.height / 2 + 15
            let armExtend = press * 20
            
            // Bench
            context.fill(
                RoundedRectangle(cornerRadius: 3).path(in: CGRect(x: 20, y: benchY, width: 80, height: 8)),
                with: .color(Color.gray.opacity(0.5))
            )
            
            // Head on bench
            context.stroke(
                Circle().path(in: CGRect(x: 25, y: benchY - 15, width: 12, height: 12)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body on bench
            var body = Path()
            body.move(to: CGPoint(x: 31, y: benchY - 5))
            body.addLine(to: CGPoint(x: 85, y: benchY - 5))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms pressing up
            let handY = benchY - 25 - armExtend
            var arms = Path()
            arms.move(to: CGPoint(x: 45, y: benchY - 5))
            arms.addLine(to: CGPoint(x: 45, y: handY))
            arms.move(to: CGPoint(x: 65, y: benchY - 5))
            arms.addLine(to: CGPoint(x: 65, y: handY))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Barbell
            context.fill(
                RoundedRectangle(cornerRadius: 2).path(in: CGRect(x: 30, y: handY - 2, width: 50, height: 4)),
                with: .color(AppTheme.accentAmber)
            )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                press = 1
            }
        }
    }
}

struct GobletSquatAnimation: View {
    var body: some View { SquatAnimation() }
}

struct TricepKickbackAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct LateralRaiseAnimation: View {
    @State private var raise: CGFloat = 0
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            let armAngle = raise * 80
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 20, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: 36))
            body.addLine(to: CGPoint(x: centerX, y: 70))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms raising to sides
            let armLength: CGFloat = 25
            let leftArmEndX = centerX - armLength * cos((90 - armAngle) * .pi / 180)
            let leftArmEndY: CGFloat = 45 - armLength * sin((90 - armAngle) * .pi / 180) + 20
            let rightArmEndX = centerX + armLength * cos((90 - armAngle) * .pi / 180)
            
            var arms = Path()
            arms.move(to: CGPoint(x: centerX, y: 45))
            arms.addLine(to: CGPoint(x: leftArmEndX, y: leftArmEndY))
            arms.move(to: CGPoint(x: centerX, y: 45))
            arms.addLine(to: CGPoint(x: rightArmEndX, y: leftArmEndY))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Dumbbells
            context.fill(
                Circle().path(in: CGRect(x: leftArmEndX - 4, y: leftArmEndY - 4, width: 8, height: 8)),
                with: .color(AppTheme.accentAmber)
            )
            context.fill(
                Circle().path(in: CGRect(x: rightArmEndX - 4, y: leftArmEndY - 4, width: 8, height: 8)),
                with: .color(AppTheme.accentAmber)
            )
            
            // Legs
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 70))
            legs.addLine(to: CGPoint(x: centerX - 12, y: 100))
            legs.move(to: CGPoint(x: centerX, y: 70))
            legs.addLine(to: CGPoint(x: centerX + 12, y: 100))
            context.stroke(legs, with: .color(color), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                raise = 1
            }
        }
    }
}

struct CableFlyAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct FacePullAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct TricepPushdownAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct WoodchopAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct MarchingAnimation: View {
    @State private var step: CGFloat = 0
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            let legLift = step * 20
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 15, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: 31))
            body.addLine(to: CGPoint(x: centerX, y: 60))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms swinging
            var arms = Path()
            arms.move(to: CGPoint(x: centerX, y: 40))
            arms.addLine(to: CGPoint(x: centerX - 15, y: 55 - legLift * 0.3))
            arms.move(to: CGPoint(x: centerX, y: 40))
            arms.addLine(to: CGPoint(x: centerX + 15, y: 55 + legLift * 0.3))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Legs marching
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 60))
            legs.addLine(to: CGPoint(x: centerX - 10, y: 75 - legLift))
            legs.addLine(to: CGPoint(x: centerX - 10, y: 95 - legLift))
            legs.move(to: CGPoint(x: centerX, y: 60))
            legs.addLine(to: CGPoint(x: centerX + 10, y: 75))
            legs.addLine(to: CGPoint(x: centerX + 10, y: 95))
            context.stroke(legs, with: .color(color), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                step = 1
            }
        }
    }
}

struct StepUpAnimation: View {
    var body: some View { MarchingAnimation() }
}

struct ShadowBoxAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct JumpingJackAnimation: View {
    @State private var jump: CGFloat = 0
    var body: some View {
        Canvas { context, size in
            let centerX = size.width / 2
            let color = AppTheme.primaryNavy
            let spread = jump * 20
            
            // Head
            context.stroke(
                Circle().path(in: CGRect(x: centerX - 8, y: 15 - jump * 5, width: 16, height: 16)),
                with: .color(color),
                lineWidth: 2
            )
            
            // Body
            var body = Path()
            body.move(to: CGPoint(x: centerX, y: 31 - jump * 5))
            body.addLine(to: CGPoint(x: centerX, y: 60 - jump * 5))
            context.stroke(body, with: .color(color), lineWidth: 2)
            
            // Arms
            var arms = Path()
            arms.move(to: CGPoint(x: centerX, y: 40 - jump * 5))
            arms.addLine(to: CGPoint(x: centerX - 20 - spread * 0.5, y: 30 - spread))
            arms.move(to: CGPoint(x: centerX, y: 40 - jump * 5))
            arms.addLine(to: CGPoint(x: centerX + 20 + spread * 0.5, y: 30 - spread))
            context.stroke(arms, with: .color(color), lineWidth: 2)
            
            // Legs
            var legs = Path()
            legs.move(to: CGPoint(x: centerX, y: 60 - jump * 5))
            legs.addLine(to: CGPoint(x: centerX - 10 - spread * 0.7, y: 95))
            legs.move(to: CGPoint(x: centerX, y: 60 - jump * 5))
            legs.addLine(to: CGPoint(x: centerX + 10 + spread * 0.7, y: 95))
            context.stroke(legs, with: .color(color), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                jump = 1
            }
        }
    }
}

struct WalkingAnimation: View {
    var body: some View { MarchingAnimation() }
}

struct CyclingAnimation: View {
    @State private var pedal: CGFloat = 0
    var body: some View {
        Image(systemName: "bicycle")
            .font(.system(size: 50))
            .foregroundColor(AppTheme.primaryNavy)
            .rotationEffect(.degrees(pedal * 5))
            .onAppear {
                withAnimation(.easeInOut(duration: 0.3).repeatForever(autoreverses: true)) {
                    pedal = 1
                }
            }
    }
}

struct RowingAnimation: View {
    var body: some View {
        Image(systemName: "figure.rower")
            .font(.system(size: 50))
            .foregroundColor(AppTheme.primaryNavy)
    }
}

struct NeckStretchAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct ShoulderStretchAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct CatCowAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct HipFlexorAnimation: View {
    var body: some View { LungeAnimation() }
}

struct HamstringStretchAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

struct QuadStretchAnimation: View {
    var body: some View { GenericExerciseAnimation() }
}

// MARK: - Muscle Badge View
struct MuscleBadge: View {
    let muscle: String
    
    var body: some View {
        Text(muscle.capitalized)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(muscleColor)
            .cornerRadius(8)
    }
    
    var muscleColor: Color {
        switch muscle.lowercased() {
        case "chest": return .red
        case "back": return .blue
        case "shoulders", "rear delts": return .orange
        case "biceps": return .purple
        case "triceps": return .pink
        case "quads": return .green
        case "hamstrings": return .teal
        case "glutes": return .indigo
        case "core", "obliques": return .yellow
        case "cardio": return .red
        default: return .gray
        }
    }
}
