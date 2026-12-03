// SPDX-License-Identifier: GPL-3.0-or-later
//
// Telltale ECU Studio: RomRaider oracle driver. Project-authored code.
//
// Loads one definition file and one ROM image with RomRaider's own editor
// model and prints, as JSON, what RomRaider makes of them: every table it
// instantiates with every cell's raw and scaled value, its verdict on each
// "Checksum Fix" table, the image after RomRaider's own checksum recompute,
// and the bytes RomRaider stores when a value is typed into a cell.
//
// RomRaider (RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352,
// GPL-2.0-or-later, docs/ecu-studio/source-ledger.md S-04) is compiled from
// an upstream checkout outside this repository by run_oracle.py and is only
// called here. No RomRaider source is copied into this file. Line numbers
// below cite that commit.
//
// What this driver does differently from the desktop editor, and why:
//  * RomRaider's Settings constructor centres a window on the screen
//    (Settings.java:285-290), which throws without a desktop session. The
//    driver allocates Settings without that constructor and sets the fields
//    the editor model reads on this path to RomRaider's own defaults
//    (Settings.java:178, 183, 186, 254, 256), except userLevel: 5 instead of
//    1 (Settings.java:185), so that a typed value reaches every table.
//  * Where the editor would open a dialog and then carry on (a scaling that
//    fails Scale.validate(), Table.java:554-561; a Checksum Fix result other
//    than 0, TableSwitch.java:56-75) the dialog is recorded in the output and
//    loading carries on in the same way.
//  * Rom.saveFile() is not called: it writes a date stamp at checksum table
//    + 204 (Rom.java:451-472) and reaches the editor window (Rom.java:597).
//    The recompute below calls the same RomChecksum.calculateRomChecksum it
//    uses, on a copy of the image, for every "checksum fix" table in table
//    order (Rom.java:443-486), without the stamp.

import java.awt.HeadlessException;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Vector;

import javax.xml.parsers.DocumentBuilderFactory;

import org.w3c.dom.Document;
import org.w3c.dom.Node;

import com.romraider.Settings;
import com.romraider.maps.DataCell;
import com.romraider.maps.Rom;
import com.romraider.maps.RomChecksum;
import com.romraider.maps.RomID;
import com.romraider.maps.Scale;
import com.romraider.maps.Table;
import com.romraider.maps.Table1D;
import com.romraider.maps.Table2D;
import com.romraider.maps.Table3D;
import com.romraider.swing.JProgressPane;
import com.romraider.swing.TableTreeNode;
import com.romraider.util.NumberUtil;
import com.romraider.util.SettingsManager;
import com.romraider.xml.ConversionLayer.ConversionLayerFactory;
import com.romraider.xml.DOMRomUnmarshaller;
import com.romraider.xml.RomAttributeParser;

public final class RomRaiderOracle {

    private RomRaiderOracle() {
    }

    /** JSON object: insertion-ordered. */
    @SuppressWarnings("serial")
    static final class Obj extends LinkedHashMap<String, Object> {
        Obj with(String key, Object value) {
            put(key, value);
            return this;
        }
    }

    /** A double carried as its exact IEEE-754 bits. */
    static final class Bits {
        final double value;

        Bits(double value) {
            this.value = value;
        }
    }

    public static void main(String[] args) throws Exception {
        final Map<String, String> opt = new LinkedHashMap<String, String>();
        for (int i = 0; i < args.length; i++) {
            if (!args[i].startsWith("--")) {
                throw new IllegalArgumentException("unexpected argument " + args[i]);
            }
            final String key = args[i].substring(2);
            if (key.equals("select-by-xmlid") || key.equals("no-tables")) {
                opt.put(key, "true");
            } else {
                opt.put(key, args[++i]);
            }
        }
        if (!opt.containsKey("definition") || !opt.containsKey("image") || !opt.containsKey("out")) {
            System.err.println("usage: RomRaiderOracle --definition <xml> --image <bin> --out <json>"
                    + " [--romid <xmlid> [--select-by-xmlid]] [--recompute-out <bin>] [--probes <tsv>]"
                    + " [--no-tables]");
            System.exit(2);
        }
        final Obj out = new Obj();
        try {
            installSettings();
            run(opt, out);
        } catch (Throwable t) {
            out.put("fatal", describe(t));
        }
        final StringBuilder b = new StringBuilder();
        write(b, out);
        Files.write(new File(opt.get("out")).toPath(), b.toString().getBytes(StandardCharsets.UTF_8));
    }

    // ------------------------------------------------------------------
    // Settings without a display.

    private static void installSettings() throws Exception {
        final Class<?> factoryClass = Class.forName("sun.reflect.ReflectionFactory");
        final Object factory = factoryClass.getMethod("getReflectionFactory").invoke(null);
        final Constructor<?> objectConstructor = Object.class.getDeclaredConstructor();
        final Constructor<?> constructor = (Constructor<?>) factoryClass
                .getMethod("newConstructorForSerialization", Class.class, Constructor.class)
                .invoke(factory, Settings.class, objectConstructor);
        final Settings settings = (Settings) constructor.newInstance();
        setField(settings, "ecuDefinitionFiles", new Vector<File>()); // Settings.java:178
        setField(settings, "calcConflictWarning", true);       // Settings.java:183
        setField(settings, "userLevel", 5);                    // Settings.java:185 has 1
        setField(settings, "saveDebugTables", true);           // Settings.java:186
        setField(settings, "scaleHeadersAndData", true);       // Settings.java:254
        setField(settings, "defaultScale", "Metric");          // Settings.java:256
        final Field cached = SettingsManager.class.getDeclaredField("settings");
        cached.setAccessible(true);
        cached.set(null, settings);
        // Rom.handleException prints instead of opening a dialog (Rom.java:272-288).
        SettingsManager.setTesting(true);
    }

    private static void setField(Object target, String name, Object value) throws Exception {
        final Field f = target.getClass().getDeclaredField(name);
        f.setAccessible(true);
        f.set(target, value);
    }

    // ------------------------------------------------------------------

    private static void run(Map<String, String> opt, Obj out) throws Exception {
        final File definition = new File(opt.get("definition"));
        final File imageFile = new File(opt.get("image"));
        final byte[] image = Files.readAllBytes(imageFile.toPath());
        final String requested = opt.get("romid");
        out.put("definition", definition.getPath());
        out.put("image", imageFile.getPath());
        out.put("imageLength", image.length);
        out.put("imageSha256", sha256(image));
        out.put("requestedRomId", requested);
        out.put("javaVersion", System.getProperty("java.version"));

        final boolean conversion = ConversionLayerFactory.requiresConversionLayer(definition);
        out.put("requiresConversionLayer", conversion);
        if (conversion) {
            out.put("loadError", "definition needs a RomRaider conversion layer; not exercised");
            return;
        }

        // As OpenImageWorker.createDocument (OpenImageWorker.java:101-142).
        final DocumentBuilderFactory factory = DocumentBuilderFactory.newInstance();
        factory.setNamespaceAware(true);
        factory.setXIncludeAware(true);
        final Document doc;
        final InputStream in = new FileInputStream(definition);
        try {
            doc = factory.newDocumentBuilder().parse(in, definition.getAbsolutePath());
        } finally {
            in.close();
        }

        // As OpenImageWorker.doInBackground (OpenImageWorker.java:238-248): the
        // definition is chosen by the internal id found in the image.
        Node romNode = new DOMRomUnmarshaller().checkDefinitionMatch(doc.getDocumentElement(), image);
        String selectedBy = romNode == null ? null : "internalId";
        if (romNode == null && requested != null && opt.containsKey("select-by-xmlid")) {
            final Method find = DOMRomUnmarshaller.class.getDeclaredMethod(
                    "findRomNodeMatch", Node.class, String.class, byte[].class);
            find.setAccessible(true);
            romNode = (Node) find.invoke(new DOMRomUnmarshaller(), doc.getDocumentElement(), requested, null);
            selectedBy = romNode == null ? null : "xmlid";
        }
        out.put("selectedBy", selectedBy);
        if (romNode == null) {
            out.put("loadError", "RomRaider found no <rom> whose internal id is in this image");
            return;
        }

        final JProgressPane progress = new JProgressPane();
        final Rom rom;
        try {
            // As OpenImageWorker.openRomWithDefinition (OpenImageWorker.java:172-176).
            rom = new DOMRomUnmarshaller().unmarshallXMLDefinition(
                    definition, doc.getDocumentElement(), romNode, image, progress);
            rom.setDocument(doc);
            rom.setDefinitionPath(definition);
        } catch (Throwable t) {
            out.put("loadError", describe(t));
            return;
        }
        out.put("romId", romId(rom.getRomID()));

        // Population as Rom.populateTables (Rom.java:290-333), with the two
        // dialogs recorded instead of shown.
        final Map<String, TableTreeNode> nodes = rom.getTableNodes();
        final List<String> checksumKeys = new ArrayList<String>();
        final List<TableTreeNode> checksumNodes = new ArrayList<TableTreeNode>();
        for (String key : new ArrayList<String>(nodes.keySet())) {
            if (key.startsWith("checksum fix")) {
                checksumKeys.add(key);
                checksumNodes.add(nodes.remove(key));
            }
        }
        final List<Object> scaleDialogs = new ArrayList<Object>();
        final List<Object[]> parked = new ArrayList<Object[]>();
        for (TableTreeNode node : nodes.values()) {
            for (Table t : withAxes(node.getTable())) {
                if (t.getType() == Table.TableType.SWITCH) {
                    continue; // Table.java:555
                }
                for (Scale s : t.getScales()) {
                    boolean valid;
                    try {
                        valid = s.validate();
                    } catch (Throwable e) {
                        valid = true;
                    }
                    if (!valid) {
                        scaleDialogs.add(new Obj()
                                .with("table", node.getTable().getName())
                                .with("part", t == node.getTable() ? "data" : t.getName())
                                .with("category", s.getCategory())
                                .with("expression", s.getExpression())
                                .with("toByte", s.getByteExpression()));
                        parked.add(new Object[] {s, s.getByteExpression()});
                        s.setByteExpression(""); // validate() is true without one (Scale.java:65)
                    }
                }
            }
        }
        out.put("scaleDialogs", scaleDialogs);
        String populateError = null;
        try {
            rom.populateTables(image, progress);
        } catch (Throwable t) {
            populateError = describe(t);
        }
        for (Object[] p : parked) {
            ((Scale) p[0]).setByteExpression((String) p[1]);
        }
        out.put("populateError", populateError);
        final List<Object> checksumDialogs = new ArrayList<Object>();
        for (int i = 0; i < checksumNodes.size(); i++) {
            final TableTreeNode node = checksumNodes.get(i);
            final Table t = node.getTable();
            nodes.put(checksumKeys.get(i), node);
            String dialog = null;
            try {
                if (t.getStorageAddress() >= 0) {
                    t.populateTable(rom);
                }
            } catch (HeadlessException e) {
                dialog = "TableSwitch.populateTable opened a dialog (TableSwitch.java:61-75)";
            } catch (IndexOutOfBoundsException e) {
                // As Rom.populateTables (Rom.java:312-318, 330-332): the table is
                // dropped, so a later save would not recompute it either.
                rom.getFaultyTables().add(t.getName());
                dialog = "faulty, dropped: " + describe(e);
            } catch (NullPointerException e) {
                rom.getFaultyTables().add(t.getName());
                dialog = "faulty, dropped: " + describe(e);
            }
            checksumDialogs.add(new Obj().with("table", t.getName()).with("dialog", dialog)
                    .with("type", String.valueOf(t.getType()))
                    .with("storageAddress", t.getStorageAddress())
                    .with("ramOffset", t.getRamOffset())
                    .with("dataSize", t.getDataSize()));
        }
        out.put("checksumDialogs", checksumDialogs);
        for (String s : rom.getFaultyTables()) {
            nodes.remove(s.toLowerCase());
        }
        out.put("faultyTables", new ArrayList<Object>(rom.getFaultyTables()));

        if (!opt.containsKey("no-tables")) {
            final List<Object> tables = new ArrayList<Object>();
            for (TableTreeNode node : nodes.values()) {
                tables.add(table(node.getTable(), image));
            }
            out.put("tables", tables);
        }

        final List<Table> checksumTables = new ArrayList<Table>();
        for (TableTreeNode node : nodes.values()) {
            final Table t = node.getTable();
            if (t.getName() != null && t.getName().toLowerCase().startsWith("checksum fix")) {
                checksumTables.add(t);
            }
        }
        final List<Object> checksums = new ArrayList<Object>();
        for (Table t : checksumTables) {
            checksums.add(checksum(image, t));
        }
        out.put("checksums", checksums);

        if (opt.containsKey("recompute-out")) {
            final byte[] copy = image.clone();
            final Obj recompute = new Obj();
            final List<Object> order = new ArrayList<Object>();
            for (Table t : checksumTables) {
                String error = null;
                try {
                    RomChecksum.calculateRomChecksum(copy, t);
                } catch (Throwable e) {
                    error = describe(e);
                }
                order.add(new Obj().with("table", t.getName()).with("error", error));
            }
            recompute.put("order", order);
            final List<Object> after = new ArrayList<Object>();
            for (Table t : checksumTables) {
                after.add(checksum(copy, t));
            }
            recompute.put("after", after);
            final File target = new File(opt.get("recompute-out"));
            Files.write(target.toPath(), copy);
            recompute.put("path", target.getPath());
            recompute.put("sha256", sha256(copy));
            out.put("recompute", recompute);
        }

        if (opt.containsKey("probes")) {
            final List<Object> probes = new ArrayList<Object>();
            final BufferedReader r = new BufferedReader(new InputStreamReader(
                    new FileInputStream(opt.get("probes")), StandardCharsets.UTF_8));
            try {
                String line;
                while ((line = r.readLine()) != null) {
                    if (!line.isEmpty()) {
                        probes.add(probe(rom, line.split("\t", -1)));
                    }
                }
            } finally {
                r.close();
            }
            out.put("probes", probes);
        }
    }

    private static List<Table> withAxes(Table t) {
        final List<Table> all = new ArrayList<Table>();
        all.add(t);
        if (t instanceof Table3D) {
            all.add(((Table3D) t).getXAxis());
            all.add(((Table3D) t).getYAxis());
        } else if (t instanceof Table2D) {
            all.add(((Table2D) t).getAxis());
        }
        return all;
    }

    private static Obj romId(RomID id) {
        return new Obj()
                .with("xmlid", id.getXmlid())
                .with("internalIdAddress", id.getInternalIdAddress())
                .with("internalIdString", id.getInternalIdString())
                .with("fileSize", id.getFileSize())
                .with("ramOffset", id.getRamOffset())
                .with("memModel", id.getMemModel())
                .with("checksumType", id.getChecksum());
    }

    // ------------------------------------------------------------------
    // Tables.

    private static int cellWidth(Table t) {
        final int type = t.getStorageType();
        if (type == Settings.STORAGE_TYPE_FLOAT) {
            return 4; // DataCell.java:161-167
        }
        if (type == Settings.STORAGE_TYPE_MOVI20 || type == Settings.STORAGE_TYPE_MOVI20S) {
            return 3; // DataCell.java:169-175
        }
        return type;
    }

    private static Obj table(Table t, byte[] image) {
        final Obj j = new Obj()
                .with("name", t.getName())
                .with("type", String.valueOf(t.getType()))
                .with("category", t.getCategory())
                .with("storageAddress", t.getStorageAddress())
                .with("ramOffset", t.getRamOffset())
                .with("beforeRam", t.isBeforeRam())
                .with("storageType", t.getStorageType())
                .with("signed", t.isSignedData())
                .with("endian", String.valueOf(t.getEndian()))
                .with("memModelEndian", String.valueOf(t.getMemModelEndian()))
                .with("dataSize", t.getDataSize())
                .with("bitMask", t.getBitMask())
                .with("locked", t.isLocked())
                .with("userLevel", t.getUserLevel())
                .with("dataLayout", String.valueOf(t.getDataLayout()))
                .with("staticData", t.isStaticDataTable())
                .with("flip", t.getFlip());
        if (t instanceof Table3D) {
            final Table3D t3 = (Table3D) t;
            j.with("sizeX", t3.getSizeX())
                    .with("sizeY", t3.getSizeY())
                    .with("swapXY", t3.getSwapXY())
                    .with("flipX", t3.getFlipX())
                    .with("flipY", t3.getFlipY())
                    .with("skipCells", t3.getSkipCells());
        }
        j.put("scale", scale(t.getCurrentScale()));
        final List<Object> scales = new ArrayList<Object>();
        for (Scale s : t.getScales()) {
            scales.add(scale(s));
        }
        j.put("scales", scales);
        final List<Object> cells = new ArrayList<Object>();
        if (t instanceof Table3D) {
            final DataCell[][] grid = ((Table3D) t).get3dData();
            final List<Object[]> ordered = new ArrayList<Object[]>();
            for (int x = 0; grid != null && x < grid.length; x++) {
                for (int y = 0; y < grid[x].length; y++) {
                    if (grid[x][y] != null) {
                        ordered.add(new Object[] {grid[x][y], x, y});
                    }
                }
            }
            Collections.sort(ordered, new Comparator<Object[]>() {
                @Override
                public int compare(Object[] a, Object[] b) {
                    return Integer.compare(((DataCell) a[0]).getIndexInTable(),
                            ((DataCell) b[0]).getIndexInTable());
                }
            });
            for (Object[] o : ordered) {
                cells.add(cell(t, (DataCell) o[0], (Integer) o[1], (Integer) o[2], image));
            }
        } else {
            final DataCell[] data = t.getData();
            for (int i = 0; data != null && i < data.length; i++) {
                if (data[i] != null) {
                    cells.add(cell(t, data[i], -1, -1, image));
                }
            }
        }
        j.put("cells", cells);
        if (t instanceof Table3D) {
            j.put("xAxis", axis(((Table3D) t).getXAxis(), image));
            j.put("yAxis", axis(((Table3D) t).getYAxis(), image));
        } else if (t instanceof Table2D) {
            j.put("axis", axis(((Table2D) t).getAxis(), image));
        }
        return j;
    }

    private static Obj axis(Table1D axis, byte[] image) {
        if (axis == null) {
            return null;
        }
        // Table2D.java:40-43 and Table3D.java:57-69 set the parent only for an
        // axis the definition declares (TableScaleUnmarshaller.java:240, 256,
        // 269); the axis object a table starts with has none.
        return table(axis, image).with("declared", axis.getAxisParent() != null);
    }

    private static Obj scale(Scale s) {
        if (s == null) {
            return null;
        }
        return new Obj()
                .with("category", s.getCategory())
                .with("name", s.getName())
                .with("unit", s.getUnit())
                .with("expression", s.getExpression())
                .with("toByte", s.getByteExpression())
                .with("format", s.getFormat())
                .with("min", s.getMin())
                .with("max", s.getMax());
    }

    private static Obj cell(Table t, DataCell c, int x, int y, byte[] image) {
        final int index = c.getIndexInTable();
        final Obj j = new Obj().with("index", index);
        if (x >= 0) {
            j.with("x", x).with("y", y);
        }
        if (c.getStaticText() != null) {
            return j.with("static", c.getStaticText());
        }
        j.put("raw", new Bits(c.getBinValue()));
        try {
            j.put("real", new Bits(c.getRealValue()));
        } catch (Throwable e) {
            j.put("realError", describe(e));
        }
        final int width = cellWidth(t);
        final int offset = t.getStorageAddress() - t.getRamOffset() + index * width;
        j.put("offset", offset);
        if (width > 0 && offset >= 0 && offset + width <= image.length) {
            j.put("bytes", hex(image, offset, width));
        }
        return j;
    }

    // ------------------------------------------------------------------
    // Checksums.

    private static Obj checksum(byte[] image, Table t) {
        final Obj j = new Obj()
                .with("table", t.getName())
                .with("type", String.valueOf(t.getType()))
                .with("storageAddress", t.getStorageAddress())
                .with("ramOffset", t.getRamOffset())
                .with("dataSize", t.getDataSize());
        // RomRaider's verdict, from its public entry point: -1 all disabled,
        // 0 all valid, k > 0 the first invalid slot counted from 1
        // (RomChecksum.java:66-99, TableSwitch.java:52-55).
        try {
            j.put("validate", RomChecksum.validateRomChecksum(image, t));
        } catch (Throwable e) {
            j.put("validateError", describe(e));
        }
        // Per slot: RomRaider's own private validateChecksum (RomChecksum.java
        // :101-108), fed the fields as validateRomChecksum reads and shifts
        // them (RomChecksum.java:71-81). Not a verdict of its own.
        final List<Object> entries = new ArrayList<Object>();
        try {
            final Method check = RomChecksum.class.getDeclaredMethod(
                    "validateChecksum", byte[].class, int.class, int.class, int.class);
            check.setAccessible(true);
            final int base = t.getStorageAddress() - t.getRamOffset();
            for (int k = 0; k * 12 < t.getDataSize(); k++) {
                final int at = base + k * 12;
                final Obj e = new Obj().with("index", k).with("offset", at);
                entries.add(e);
                try {
                    final int start = (int) RomAttributeParser.parseByteValue(image, Settings.Endian.BIG, at, 4, true);
                    final int end = (int) RomAttributeParser.parseByteValue(image, Settings.Endian.BIG, at + 4, 4, true);
                    final int stored = (int) RomAttributeParser.parseByteValue(image, Settings.Endian.BIG, at + 8, 4, true);
                    final int shift = (start == 0 && end == 0) ? 0 : t.getRamOffset();
                    e.with("start", start).with("end", end).with("stored", stored)
                            .with("startShifted", start - shift).with("endShifted", end - shift)
                            .with("firstSlotDisablesAll", k == 0 && start - shift == 0
                                    && end - shift == 0 && stored == Settings.CHECK_TOTAL);
                    try {
                        e.put("result", check.invoke(null, image, start - shift, end - shift, stored));
                    } catch (InvocationTargetException ex) {
                        e.put("resultError", describe(ex.getCause()));
                    }
                } catch (Throwable ex) {
                    e.put("readError", describe(ex));
                }
            }
        } catch (NoSuchMethodException ex) {
            j.put("entriesError", describe(ex));
        }
        j.put("entries", entries);
        return j;
    }

    // ------------------------------------------------------------------
    // Encode probes: a value typed into one cell, as DataCell.setRealValue
    // (DataCell.java:428-458) stores it. Each probe is undone afterwards.

    private static Obj probe(Rom rom, String[] f) {
        // table, part (data|x|y|axis), x, y, value as typed
        final Obj j = new Obj().with("table", f[0]).with("part", f[1])
                .with("x", Integer.parseInt(f[2])).with("y", Integer.parseInt(f[3])).with("input", f[4]);
        try {
            j.put("parsed", new Bits(NumberUtil.doubleValue(f[4])));
        } catch (Throwable e) {
            j.put("parseError", describe(e));
        }
        final TableTreeNode node = rom.getTableNodes().get(f[0].toLowerCase());
        if (node == null || !node.getTable().getName().equals(f[0])) {
            return j.with("error", "no such table");
        }
        Table t = node.getTable();
        if (f[1].equals("x")) {
            t = ((Table3D) t).getXAxis();
        } else if (f[1].equals("y")) {
            t = ((Table3D) t).getYAxis();
        } else if (f[1].equals("axis")) {
            t = ((Table2D) t).getAxis();
        }
        final int x = Integer.parseInt(f[2]);
        final int y = Integer.parseInt(f[3]);
        final DataCell cell = t instanceof Table3D ? ((Table3D) t).get3dData()[x][y] : t.getData()[x];
        final byte[] bin = rom.getBinary();
        final int width = cellWidth(t);
        final int offset = t.getStorageAddress() - t.getRamOffset() + cell.getIndexInTable() * width;
        final byte[] before = new byte[width];
        System.arraycopy(bin, offset, before, 0, width);
        j.with("offset", offset).with("bytesBefore", hex(before, 0, width))
                .with("rawBefore", new Bits(cell.getBinValue()));
        try {
            cell.setRealValue(f[4]);
            j.with("rawAfter", new Bits(cell.getBinValue()))
                    .with("realAfter", new Bits(cell.getRealValue()))
                    .with("bytesAfter", hex(bin, offset, width));
        } catch (Throwable e) {
            j.put("error", describe(e));
        } finally {
            System.arraycopy(before, 0, bin, offset, width);
            cell.updateBinValueFromMemory();
            cell.checkForDataUpdates();
        }
        return j;
    }

    // ------------------------------------------------------------------

    private static String describe(Throwable t) {
        if (t == null) {
            return null;
        }
        final StackTraceElement[] st = t.getStackTrace();
        final StringBuilder b = new StringBuilder(t.getClass().getName());
        if (t.getMessage() != null) {
            b.append(": ").append(t.getMessage());
        }
        for (int i = 0; i < st.length && i < 4; i++) {
            b.append(" @").append(st[i].getClassName()).append(':').append(st[i].getLineNumber());
        }
        return b.toString();
    }

    private static String sha256(byte[] data) throws Exception {
        return hex(MessageDigest.getInstance("SHA-256").digest(data), 0, 32);
    }

    private static String hex(byte[] data, int offset, int length) {
        final StringBuilder b = new StringBuilder(length * 2);
        for (int i = offset; i < offset + length; i++) {
            b.append(Character.forDigit((data[i] >> 4) & 0xf, 16)).append(Character.forDigit(data[i] & 0xf, 16));
        }
        return b.toString();
    }

    // ------------------------------------------------------------------
    // JSON output.

    private static void write(StringBuilder b, Object v) {
        if (v == null) {
            b.append("null");
        } else if (v instanceof String) {
            str(b, (String) v);
        } else if (v instanceof Boolean || v instanceof Integer || v instanceof Long) {
            b.append(v);
        } else if (v instanceof Double) {
            num(b, (Double) v);
        } else if (v instanceof Bits) {
            final double d = ((Bits) v).value;
            b.append("{\"bits\":\"").append(String.format("%016x", Double.doubleToRawLongBits(d)))
                    .append("\",\"value\":");
            num(b, d);
            b.append('}');
        } else if (v instanceof Map) {
            b.append('{');
            boolean first = true;
            for (Map.Entry<?, ?> e : ((Map<?, ?>) v).entrySet()) {
                if (!first) {
                    b.append(',');
                }
                first = false;
                str(b, String.valueOf(e.getKey()));
                b.append(':');
                write(b, e.getValue());
            }
            b.append('}');
        } else if (v instanceof List) {
            b.append('[');
            boolean first = true;
            for (Object o : (List<?>) v) {
                if (!first) {
                    b.append(',');
                }
                first = false;
                write(b, o);
            }
            b.append(']');
        } else {
            str(b, String.valueOf(v));
        }
    }

    private static void num(StringBuilder b, double v) {
        if (Double.isNaN(v) || Double.isInfinite(v)) {
            str(b, Double.toString(v));
        } else {
            b.append(Double.toString(v));
        }
    }

    private static void str(StringBuilder b, String s) {
        b.append('"');
        for (int i = 0; i < s.length(); i++) {
            final char c = s.charAt(i);
            if (c == '"' || c == '\\') {
                b.append('\\').append(c);
            } else if (c < 0x20 || c > 0x7e) {
                b.append(String.format("\\u%04x", (int) c));
            } else {
                b.append(c);
            }
        }
        b.append('"');
    }
}
