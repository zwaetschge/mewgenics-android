package ch.plum.mewgenics;

import org.libsdl.app.SDLActivity;

/** Runs the recompiled game: SDL3 hosts the window, input and audio; libmain.so is the game. */
public class MewActivity extends SDLActivity {
    @Override protected String[] getLibraries() {
        return new String[] { "SDL3", "main" };
    }

    @Override protected String[] getArguments() {
        return new String[] { Launcher.gameDir(this).getAbsolutePath(), Launcher.userDir(this).getAbsolutePath() };
    }
}
