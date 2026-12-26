"""Observe only a user-selected rectangle from a portal-approved source."""
import sys
import time
import subprocess
from PySide6.QtCore import Qt, QRect, QTimer
from PySide6.QtWidgets import QApplication, QLabel, QRubberBand
from PySide6.QtGui import QPixmap
from PySide6.QtMultimedia import QMediaCaptureSession, QVideoSink, QScreenCapture

app = QApplication(sys.argv)
app.setQuitOnLastWindowClosed(False)
capture, session, sink = QScreenCapture(), QMediaCaptureSession(), QVideoSink()
session.setScreenCapture(capture)
session.setVideoSink(sink)


class Picker(QLabel):
    def __init__(self):
        super().__init__()
        self.band = QRubberBand(QRubberBand.Rectangle, self)
        self.setWindowTitle("Select an area to watch · Esc to cancel")
        self.setCursor(Qt.CrossCursor)
        self.area = self.previous = None
        self.tick = 0

    def keyPressEvent(self, e):
        if e.key() == Qt.Key_Escape:
            app.quit()

    def mousePressEvent(self, e):
        self.origin = e.pos()
        self.band.setGeometry(QRect(self.origin, self.origin))
        self.band.show()

    def mouseMoveEvent(self, e):
        if self.band.isVisible():
            self.band.setGeometry(QRect(self.origin, e.pos()).normalized())

    def mouseReleaseEvent(self, e):
        rect = self.band.geometry().intersected(self.rect())
        if rect.width()<5 or rect.height()<5:
            return
        self.area = QRect(round(rect.x()*self.ratio),round(rect.y()*self.ratio),
                          round(rect.width()*self.ratio),round(rect.height()*self.ratio))
        self.hide()
        self.clear()
        self.tick = time.monotonic()+1
        print("Watching selected area",flush=True)

    def frame(self, f):
        if self.isVisible() or time.monotonic()<self.tick or not f.isValid():
            return
        image = f.toImage()
        if image.isNull():
            return
        if self.area is None:
            pic = QPixmap.fromImage(image).scaled(960,600,Qt.KeepAspectRatio,Qt.SmoothTransformation)
            self.ratio = image.width()/pic.width()
            self.setPixmap(pic)
            self.setFixedSize(pic.size())
            self.show()
            self.raise_()
            return
        self.tick = time.monotonic()+1
        current = image.copy(self.area).scaled(64,36,Qt.IgnoreAspectRatio,Qt.SmoothTransformation)
        if self.previous is not None:
            diff = sum(abs(a-b) for a,b in zip(current.constBits(),self.previous.constBits()))
            if diff > current.sizeInBytes()*2:
                subprocess.Popen(["notify-send","Pico Island","The selected area changed"])
                print("Change detected",flush=True)
                app.quit()
        self.previous = current


picker = Picker()
capture.errorOccurred.connect(lambda *_:app.exit(1))
sink.videoFrameChanged.connect(picker.frame)
QTimer.singleShot(0,capture.start)
sys.exit(app.exec())
