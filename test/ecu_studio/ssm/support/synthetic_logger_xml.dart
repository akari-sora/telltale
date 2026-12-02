library;

import 'dart:convert';

/// A synthetic definition in the RomRaider logger.xml layout. Every id, name
/// and address is invented for these tests; nothing is taken from a real
/// definition file. The structure follows definitions/logger.dtd in
/// RomRaider/RomRaider@9ee89f863c653105c673c694216128b8a426c352.
///
/// Capability gates are written against the init vector used by the tests
/// (data index 8 = 0xF3, index 9 = 0xFA): bits 7,6,5,4,1,0 of byte 8 and bits
/// 7,6,5,4,3,1 of byte 9 are set.
const String syntheticLoggerXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<logger version="synthetic-1">
  <protocols>
    <protocol id="OTHER" baud="1" databits="8" stopbits="1" parity="0" connect_timeout="1" send_timeout="1">
      <parameters>
        <parameter id="X1" name="Other Protocol" desc="" ecubyteindex="8" ecubit="7" target="1">
          <address>0x000001</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
      </parameters>
    </protocol>
    <protocol id="SSM" baud="4800" databits="8" stopbits="1" parity="0" connect_timeout="2000" send_timeout="55">
      <transports>
        <transport id="iso15765" name="CAN" desc="synthetic">
          <module id="ecu" address="0x7E0" desc="synthetic" tester="0x7E8"/>
        </transport>
      </transports>
      <parameters>
        <parameter id="P1" name="Test Load" desc="synthetic load" ecubyteindex="8" ecubit="7" target="1">
          <address>0x000007</address>
          <conversions><conversion units="%" expr="x*100/255" format="0.00"/></conversions>
        </parameter>
        <parameter id="P2" name="Test Temp" desc="" ecubyteindex="8" ecubit="6" target="3">
          <address>0x000008</address>
          <conversions>
            <conversion units="C" expr="x-40" format="0"/>
            <conversion units="F" expr="32+9*(x-40)/5" format="0"/>
          </conversions>
        </parameter>
        <parameter id="P8" name="Test Speed" desc="" ecubyteindex="8" ecubit="0" target="1">
          <address length="2">0x00000E</address>
          <conversions><conversion units="rpm" expr="x/4" format="0"/></conversions>
        </parameter>
        <parameter id="P_OFF" name="Gate Clear" desc="" ecubyteindex="8" ecubit="3" target="1">
          <address>0x000020</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_NOGATE" name="No Gate" desc="" target="1">
          <address>0x000021</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_FAR" name="Gate Past End" desc="" ecubyteindex="200" ecubit="0" target="1">
          <address>0x000022</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_PREFIX" name="Gate In Id" desc="" ecubyteindex="3" ecubit="0" target="1">
          <address>0x000023</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_DERIVED" name="Derived" desc="" target="1">
          <depends><ref parameter="P1"/><ref parameter="P8"/></depends>
          <conversions><conversion units="u" expr="P1*P8" format="0.00"/></conversions>
        </parameter>
        <parameter id="P_BADEXPR" name="Bad Expr" desc="" ecubyteindex="8" ecubit="5" target="1">
          <address>0x000024</address>
          <conversions>
            <conversion units="a" expr="sqrt(x)" format="0.00"/>
            <conversion units="b" expr="x*2" format="0.0"/>
          </conversions>
        </parameter>
        <parameter id="P_S16" name="Signed Word" desc="" ecubyteindex="8" ecubit="4" target="1">
          <address length="2">0x000030</address>
          <conversions><conversion units="u" expr="x/10" format="0.0" storagetype="int16"/></conversions>
        </parameter>
        <parameter id="P_LE" name="Little Word" desc="" ecubyteindex="8" ecubit="1" target="1">
          <address length="2">0x000032</address>
          <conversions><conversion units="u" expr="x" format="0" storagetype="uint16" endian="little"/></conversions>
        </parameter>
        <parameter id="P_F32" name="Float" desc="" ecubyteindex="9" ecubit="7" target="1">
          <address length="4">0x000040</address>
          <conversions><conversion units="u" expr="x*2" format="0.000" storagetype="float"/></conversions>
        </parameter>
        <parameter id="P_S8" name="Signed Byte" desc="" ecubyteindex="9" ecubit="6" target="1">
          <address>0x000044</address>
          <conversions><conversion units="u" expr="x" format="0" storagetype="int8"/></conversions>
        </parameter>
        <parameter id="P_U32" name="Wide" desc="" ecubyteindex="9" ecubit="5" target="1">
          <address length="4">0x000048</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_WIDTH" name="Width Mismatch" desc="" ecubyteindex="9" ecubit="4" target="1">
          <address>0x000050</address>
          <conversions><conversion units="u" expr="x" format="0" storagetype="int16"/></conversions>
        </parameter>
        <parameter id="P_LEN3" name="Three Bytes" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address length="3">0x000054</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_MULTI" name="Two Addresses" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address>0x000058</address>
          <address>0x00005A</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_BIT" name="Address Bit" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address bit="4">0x000061</address>
          <conversions><conversion units="flag" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_ENDIAN" name="Bad Endian" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address length="2">0x000064</address>
          <conversions><conversion units="u" expr="x" format="0" endian="middle"/></conversions>
        </parameter>
        <parameter id="P_FORMAT" name="Bad Format" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address>0x000066</address>
          <conversions><conversion units="u" expr="x" format="#.##"/></conversions>
        </parameter>
        <parameter id="P_STORAGE" name="Bad Storage" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address>0x000067</address>
          <conversions><conversion units="u" expr="x" format="0" storagetype="uint64"/></conversions>
        </parameter>
        <parameter id="P_NOCONV" name="No Conversion" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address>0x000068</address>
        </parameter>
        <parameter id="P_BADADDR" name="Bad Address" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address>0x1000000</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_EDGE" name="Past Top" desc="" ecubyteindex="9" ecubit="3" target="1">
          <address length="2">0xFFFFFF</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
        <parameter id="P_BADGATE" name="Bad Gate" desc="" ecubyteindex="8" ecubit="9" target="1">
          <address>0x000069</address>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </parameter>
      </parameters>
      <switches>
        <switch id="S1" name="Test Switch" desc="" byte="0x000062" bit="3" ecubyteindex="9" target="1"/>
        <switch id="S_OFF" name="Switch Clear" desc="" byte="0x000063" bit="2" ecubyteindex="9" target="1"/>
        <switch id="S_NOGATE" name="Switch No Gate" desc="" byte="0x000063" bit="1" target="1"/>
      </switches>
      <dtcodes>
        <dtcode id="D1" name="Ignored" desc="" tmpaddr="0x000090" memaddr="0x000091" bit="0"/>
      </dtcodes>
      <ecuparams>
        <ecuparam id="E1" name="Test Ext" desc="" target="1">
          <ecu id="5B125A4007,0000000001"><address length="4">0xFF6000</address></ecu>
          <ecu id="0000000002"><address>0x020000</address></ecu>
          <conversions><conversion units="deg" expr="x" format="0.00" storagetype="float"/></conversions>
        </ecuparam>
        <ecuparam id="E2" name="Other Ecu Only" desc="" target="1">
          <ecu id="0000000003,5b125a4007, 5B125A4007"><address>0x020004</address></ecu>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </ecuparam>
        <ecuparam id="E3" name="Listed Twice" desc="" target="1">
          <ecu id="5B125A4007"><address>0x020008</address></ecu>
          <ecu id="5B125A4007"><address>0x02000C</address></ecu>
          <conversions><conversion units="u" expr="x" format="0"/></conversions>
        </ecuparam>
      </ecuparams>
    </protocol>
  </protocols>
</logger>
''';

List<int> syntheticLoggerBytes() => utf8.encode(syntheticLoggerXml.trimLeft());

/// ECU init answer from the comment in RomRaider SSMProtocol.java line 128:
/// `000007E8 EA A21011 5B125A4007 F3FAC98E0B81FEAC00820046CE54F...`.
/// The CAN id is not part of the application PDU, and the trailing half
/// nibble of the truncated comment is dropped.
const List<int> romRaiderInitVector = [
  0xEA, 0xA2, 0x10, 0x11, 0x5B, 0x12, 0x5A, 0x40, 0x07, //
  0xF3, 0xFA, 0xC9, 0x8E, 0x0B, 0x81, 0xFE, 0xAC, 0x00, 0x82, 0x00, 0x46,
  0xCE, 0x54,
];
