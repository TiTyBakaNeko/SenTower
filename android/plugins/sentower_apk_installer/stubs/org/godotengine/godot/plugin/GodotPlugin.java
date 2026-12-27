package org.godotengine.godot.plugin;

import android.app.Activity;
import android.content.Context;
import java.util.Collections;
import java.util.List;
import org.godotengine.godot.Godot;

/** Compile-time stub only; excluded from final DEX (linked against Godot runtime DEX). */
public abstract class GodotPlugin {
    public GodotPlugin(Godot godot) {}
    public abstract String getPluginName();
    public List<String> getPluginMethods() { return Collections.emptyList(); }
    protected Activity getActivity() { return null; }
    protected Context getContext() { return null; }
    protected Godot getGodot() { return null; }
}
