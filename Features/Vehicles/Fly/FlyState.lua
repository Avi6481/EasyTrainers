local FlyState = {
    Idle = 0,
    Flying = 1,
    Landing = 2,
    Settling = 3
}

local function Zero()
    return { x = 0, y = 0, z = 0 }
end

function FlyState.Pad()
    return { Gas = 0, Brake = 0, Pitch = 0, Roll = 0, Yaw = 0, Climb = 0, Boosting = false }
end

function FlyState.New()
    return {
        State = FlyState.Idle,
        Water = false,
        TryAt = 0,
        CheckAt = 0,
        HeightAt = 0,
        Height = 0,
        Put = Zero(),
        Jump = 0,
        Lost = 0,
        Pressed = 0,
        Mass = 1500,
        Ride = 0.35,
        Half = { x = 1, y = 2, z = 0.7 },
        Rise = 0,
        Shift = 0,
        Spokes = {},
        FlipPitch = 1,
        FlipRoll = 1,
        At = Zero(),
        Move = Zero(),
        Speed = 0,
        Pitch = 0,
        Roll = 0,
        Yaw = 0,
        PitchRate = 0,
        RollRate = 0,
        YawRate = 0,
        Lift = 0,
        Front = { x = 0, y = 1, z = 0 },
        Right = { x = 1, y = 0, z = 0 },
        Up = { x = 0, y = 0, z = 1 },
        Touching = false,
        Floor = { x = 0, y = 0, z = 1 },
        Stuck = 0,
        BoxOff = false,
        BoxSure = false,
        HitNormals = {},
        HitDepths = {},
        FallFor = 0,
        RestFor = 0,
        RestZ = 0,
        Final = Zero(),
        Goal = Zero(),
        Wait = 0,
        Tries = 0,
        PushedAt = 0,
        Pad = FlyState.Pad()
    }
end

return FlyState
