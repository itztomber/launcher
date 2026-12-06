mod gamepad;
mod launcher;

use std::process::ExitCode;
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};

fn main() -> ExitCode {
    let mut application = QGuiApplication::new();
    application
        .pin_mut()
        .set_organization_name(&QString::from("Consolified"));
    application
        .pin_mut()
        .set_application_name(&QString::from("Consolified"));
    let mut engine = QQmlApplicationEngine::new();

    let failed = Arc::new(AtomicBool::new(false));
    let load_failed = Arc::clone(&failed);
    let _connection = engine
        .pin_mut()
        .on_object_creation_failed(move |_, _| load_failed.store(true, Ordering::Relaxed));
    engine
        .pin_mut()
        .load(&QUrl::from("qrc:/qt/qml/Consolified/qml/Main.qml"));

    if failed.load(Ordering::Relaxed) {
        return ExitCode::FAILURE;
    }
    if application.pin_mut().exec() == 0 {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}
