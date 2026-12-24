// 744046 (74HC4046A) phase-locked loop with VCO, scripted from the TI CD74HC4046A datasheet (SCHS204J).
//
// Phase comparators (digital):
//   PC1OUT = SIGIN xor COMPIN.
//   PC2: positive edge-triggered phase and frequency detector: SIGIN rising sets "up", COMPIN rising sets "down",
//        both set resets both. PC2OUT: up = high, down = low, neither = 3-state. PCPOUT high while PC2OUT is 3-state.
//   PC3: RS flip-flop, set by SIGIN rising, reset by COMPIN rising.
// VCO: C1 between C1A and C1B, R1 from R1 to GND, optional R2 from R2 to GND (frequency offset).
//   The R1 pin is held at VCOIN - 0.4 V and the R2 pin at 0.9*VCC, each through a 100 Ohm sense resistance, so the
//   currents I1 = (VCOIN - 0.4)/R1 and I2 = 0.9*VCC/R2 are measured (the real chip's VCO is also current driven).
//   C1 is measured at the start: 1 uA into C1A (C1B low) for 20 us.
//   f = (I1 + I2) / (4 * C1 * 0.116 V), i.e. f = 2.15*(VCOIN - 0.4)/(R1*C1) + 9.7/(R2*C1): fitted to the datasheet
//   typical curves (Figures 17-21 and 27, VCC = 4.5 V). VCOOUT is generated with timed events (50 % duty), each half
//   period computed from the currents at its start. C1A and C1B stay low after the measurement.
// DEMOUT = VCOIN (output resistance 25 Ohm, datasheet RD). INH high: VCO stopped (VCOOUT low) and DEMOUT off.

// PinModes: undef_mode=0, input, openCo, output, source

const double VCC  = 5.0;
const double DV   = 0.116;    // VCO constant: f = I/(4*C1*DV)
const double V0   = 0.4;      // VCOIN offset of the R1 current
const double V2   = 0.9*VCC;  // R2 pin voltage
const double RS   = 100;      // sense resistance of the R1/R2 drivers
const double RBIG = 1e9;      // C1 measurement: 1000 V through 1 GOhm = 1 uA
const double VBIG = 1000;

IoPin@ sigPin = component.getPin("SI");
IoPin@ cmpPin = component.getPin("CI");
IoPin@ p1Pin  = component.getPin("P1");
IoPin@ p2Pin  = component.getPin("P2");
IoPin@ p3Pin  = component.getPin("P3");
IoPin@ ppPin  = component.getPin("PP");
IoPin@ voPin  = component.getPin("VO");
IoPin@ inhPin = component.getPin("IH");
IoPin@ caPin  = component.getPin("CA");
IoPin@ cbPin  = component.getPin("CB");
IoPin@ viPin  = component.getPin("VI");
IoPin@ dmPin  = component.getPin("DM");
IoPin@ r1Pin  = component.getPin("RA");
IoPin@ r2Pin  = component.getPin("RB");

bool m_sig; bool m_cmp; bool m_up; bool m_dn; bool m_p3;
int    m_state;     // 0, 1: measuring C1; 2: running
double m_c1;        // measured C1 (F)
double m_vc; uint64 m_tc;
bool   m_vco; bool m_run; uint64 m_next;
double m_i;         // VCO current I1 + I2
double m_d1; double m_dd; bool m_demOn;

void setup(){}

void reset()
{
    sigPin.setPinMode( 1 ); cmpPin.setPinMode( 1 ); inhPin.setPinMode( 1 ); viPin.setPinMode( 1 );
    p1Pin.setPinMode( 3 ); p2Pin.setPinMode( 3 ); p3Pin.setPinMode( 3 ); ppPin.setPinMode( 3 ); voPin.setPinMode( 3 );
    dmPin.setPinMode( 3 ); dmPin.setImpedance( 25 ); m_demOn = true; m_dd = -1;
    r1Pin.setPinMode( 3 ); r1Pin.setImpedance( RS ); m_d1 = -1;
    r2Pin.setPinMode( 3 ); r2Pin.setImpedance( RS ); r2Pin.setOutHighV( V2 ); r2Pin.setOutState( true );

    sigPin.changeCallBack( element, true ); cmpPin.changeCallBack( element, true );
    inhPin.changeCallBack( element, true ); viPin.changeCallBack( element, true );
    r1Pin.changeCallBack( element, true );  r2Pin.changeCallBack( element, true );

    m_sig = sigPin.getInpState(); m_cmp = cmpPin.getInpState();
    m_up = false; m_dn = false; m_p3 = false;
    m_vco = false; m_run = false; m_i = 0; m_c1 = 0;
    voPin.setOutState( false );

    // C1 measurement: C1A driven with 1 uA, C1B low
    cbPin.setPinMode( 3 ); cbPin.setOutState( false );
    caPin.setPinMode( 3 ); caPin.setImpedance( RBIG ); caPin.setOutHighV( VBIG ); caPin.setOutState( true );
    m_state = 0;
    component.addEvent( 5000000 );   // first reading at 5 us
    voltChanged();
}

double capV(){ return caPin.getVoltage() - cbPin.getVoltage(); }

void runEvent()
{
    uint64 now = component.circTime();
    if( m_state == 0 ){ m_vc = capV(); m_tc = now; m_state = 1; component.addEvent( 20000000 ); return; }
    if( m_state == 1 )
    {
        double dv = capV() - m_vc;
        double i  = (VBIG - caPin.getVoltage())/RBIG;
        m_c1 = 0;
        if( dv > 0 ) m_c1 = i*double(now - m_tc)*1e-12/dv;
        caPin.setImpedance( 1 ); caPin.setOutState( false );  // discharge, keep low
        m_state = 2;
        voltChanged();
        return;
    }
    if( !m_run || now != m_next ) return;   // stale event
    m_vco = !m_vco;
    voPin.setOutState( m_vco );
    schedule();
}

void schedule()
{
    if( m_state != 2 || m_i <= 0 || m_c1 <= 0 || inhPin.getInpState() ){ m_run = false; return; }
    double half = 2*m_c1*DV/m_i;            // seconds
    uint64 ps = uint64( half*1e12 );
    if( ps < 1000 ) ps = 1000;              // 1 ns minimum
    m_next = component.circTime() + ps;
    m_run = true;
    component.addEvent( ps );
}

bool differ( double a, double b ){ double d = a - b; return d > 1e-9 || d < -1e-9; }

void drive( IoPin@ pin, double v ){ pin.setOutHighV( v ); pin.setOutState( true ); }

void voltChanged()
{
    // ---- phase comparators
    bool s = sigPin.getInpState();
    bool c = cmpPin.getInpState();
    if( s && !m_sig ){ m_up = true; m_p3 = true;  }
    if( c && !m_cmp ){ m_dn = true; m_p3 = false; }
    if( m_up && m_dn ){ m_up = false; m_dn = false; }
    m_sig = s; m_cmp = c;
    p1Pin.setOutState( s != c );
    if     ( m_up ){ p2Pin.setStateZ( false ); p2Pin.setOutState( true );  }
    else if( m_dn ){ p2Pin.setStateZ( false ); p2Pin.setOutState( false ); }
    else             p2Pin.setStateZ( true );
    ppPin.setOutState( !m_up && !m_dn );
    p3Pin.setOutState( m_p3 );

    // ---- VCO input, demodulator, VCO current
    bool inh = inhPin.getInpState();
    double vin = viPin.getVoltage();
    if( inh ){ if( m_demOn ){ dmPin.setStateZ( true ); m_demOn = false; } }
    else
    {
        if( !m_demOn ){ dmPin.setStateZ( false ); dmPin.setImpedance( 25 ); m_demOn = true; m_dd = -1; }
        if( differ( vin, m_dd ) ){ drive( dmPin, vin ); m_dd = vin; }
    }
    double t1 = vin - V0; if( t1 < 0 ) t1 = 0;
    if( differ( t1, m_d1 ) ){ drive( r1Pin, t1 ); m_d1 = t1; }
    double i1 = (m_d1 - r1Pin.getVoltage())/RS; if( i1 < 0 ) i1 = 0;
    double i2 = (V2   - r2Pin.getVoltage())/RS; if( i2 < 0 ) i2 = 0;
    m_i = i1 + i2;

    if( inh ){ if( m_vco ){ m_vco = false; voPin.setOutState( false ); } m_run = false; }
    else if( !m_run && m_state == 2 ) schedule();
}
