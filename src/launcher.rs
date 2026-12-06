use std::pin::Pin;

use cxx_qt_lib::QString;

use crate::gamepad;

#[cxx_qt::bridge(qml_module = "Consolified")]
mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        type Launcher = super::LauncherState;

        #[qinvokable]
        fn instance_name(self: &Launcher, index: i32) -> QString;

        #[qinvokable]
        fn instance_details(self: &Launcher, index: i32) -> QString;

        #[qinvokable]
        fn poll_gamepad(self: Pin<&mut Launcher>);

        #[qsignal]
        fn gamepad_action(self: Pin<&mut Launcher>, action: QString);
    }
}

#[derive(Default)]
pub struct LauncherState;

const INSTANCES: [(&str, &str); 4] = [
    ("Основной", "Fabric 1.21.10  •  18 модов"),
    ("Моды", "Forge 1.20.1"),
    ("Сборка", "Quilt 1.19.2"),
    ("Технический", "Fabric 1.21.1"),
];

impl ffi::Launcher {
    fn instance_name(&self, index: i32) -> QString {
        QString::from(INSTANCES.get(index as usize).map_or("", |entry| entry.0))
    }

    fn instance_details(&self, index: i32) -> QString {
        QString::from(INSTANCES.get(index as usize).map_or("", |entry| entry.1))
    }

    fn poll_gamepad(mut self: Pin<&mut Self>) {
        for action in gamepad::poll() {
            self.as_mut().gamepad_action(QString::from(action));
        }
    }
}
