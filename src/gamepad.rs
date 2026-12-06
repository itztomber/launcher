use std::cell::RefCell;
use std::collections::HashMap;
use std::time::{Duration, Instant};

use sdl3::event::Event;
use sdl3::gamepad::{Axis, Button, Gamepad};
use sdl3::joystick::JoystickId;

thread_local! {
    static INPUT: RefCell<Option<GamepadInput>> = RefCell::new(GamepadInput::new().ok());
}

pub fn poll() -> Vec<&'static str> {
    INPUT.with_borrow_mut(|input| input.as_mut().map_or_else(Vec::new, GamepadInput::poll))
}

struct GamepadInput {
    events: sdl3::EventPump,
    gamepads: HashMap<JoystickId, Gamepad>,
    subsystem: sdl3::GamepadSubsystem,
    _sdl: sdl3::Sdl,
    stick: Option<(JoystickId, &'static str, Instant)>,
}

impl GamepadInput {
    fn new() -> Result<Self, Box<dyn std::error::Error>> {
        let sdl = sdl3::init()?;
        let subsystem = sdl.gamepad()?;
        let events = sdl.event_pump()?;
        let mut input = Self {
            events,
            gamepads: HashMap::new(),
            subsystem,
            _sdl: sdl,
            stick: None,
        };

        for id in input.subsystem.gamepads()? {
            input.open(id);
        }
        Ok(input)
    }

    fn open(&mut self, id: JoystickId) {
        if let std::collections::hash_map::Entry::Vacant(entry) = self.gamepads.entry(id)
            && let Ok(gamepad) = self.subsystem.open(id)
        {
            entry.insert(gamepad);
        }
    }

    fn poll(&mut self) -> Vec<&'static str> {
        let mut actions = Vec::new();
        while let Some(event) = self.events.poll_event() {
            match event {
                Event::GamepadAdded { which, .. } => self.open(which),
                Event::GamepadRemoved { which, .. } => {
                    self.gamepads.remove(&which);
                }
                Event::GamepadButtonDown { button, .. } => {
                    if let Some(action) = button_action(button) {
                        actions.push(action);
                    }
                }
                _ => {}
            }
        }

        let now = Instant::now();
        let direction = self
            .gamepads
            .iter()
            .filter_map(|(&id, pad)| stick_direction(pad).map(|action| (id, action)))
            .min_by_key(|&(id, _)| id);

        match (self.stick, direction) {
            (_, None) => self.stick = None,
            (Some((id, action, next)), Some(current)) if (id, action) == current => {
                if now >= next {
                    actions.push(action);
                    self.stick = Some((id, action, now + Duration::from_millis(125)));
                }
            }
            (_, Some((id, action))) => {
                actions.push(action);
                self.stick = Some((id, action, now + Duration::from_millis(330)));
            }
        }
        actions
    }
}

fn stick_direction(gamepad: &Gamepad) -> Option<&'static str> {
    let x = gamepad.axis(Axis::LeftX);
    let y = gamepad.axis(Axis::LeftY);
    const DEAD_ZONE: u16 = 16_000;

    if x.unsigned_abs().max(y.unsigned_abs()) < DEAD_ZONE {
        return None;
    }
    if x.unsigned_abs() >= y.unsigned_abs() {
        Some(if x < 0 { "left" } else { "right" })
    } else {
        Some(if y < 0 { "up" } else { "down" })
    }
}

fn button_action(button: Button) -> Option<&'static str> {
    match button {
        Button::DPadLeft => Some("left"),
        Button::DPadRight => Some("right"),
        Button::DPadUp => Some("up"),
        Button::DPadDown => Some("down"),
        Button::South => Some("accept"),
        Button::East => Some("back"),
        Button::West => Some("profileSettings"),
        Button::North => Some("instance"),
        Button::Start => Some("play"),
        Button::Back => Some("settings"),
        _ => None,
    }
}
