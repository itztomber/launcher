use cxx_qt_build::{CxxQtBuilder, QmlModule};

fn main() {
    CxxQtBuilder::new_qml_module(QmlModule::new("Consolified").qml_file("qml/Main.qml"))
        .qrc_resources(["qml/play.svg", "qml/Inter.ttf", "qml/Inter-OFL.txt"])
        .qt_module("Network")
        .files(["src/launcher.rs"])
        .build();
}
