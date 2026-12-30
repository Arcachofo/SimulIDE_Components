// 744538 dual precision monostable (TI CD74HC4538), from the 74123 script.
// Trigger: A rising with B high, or B falling with A low = rising edge of (A or not B). Retriggerable.
// Timing as on the real chip: a trigger discharges the external capacitor (between C and RC) through a MOSFET in the
// subcircuit (RDSon 1 Ohm, RC to ground; this script drives its gate),
// then it charges through the timing resistor (RC to Vcc) and the pulse ends when RC reaches
// Vth = 2.5171 V (from 0 V), which gives tw = 0.7 * R * C (datasheet). Charging starts at the voltage the discharge reached,
// and the end threshold is set from it, so the time is K * R * C whatever that voltage is.
// Retriggerable: a trigger while the capacitor charges starts the timing again.
// !R low ends the pulse at once and blocks triggers; !R rising never triggers (truth table: only A/B edges).
// The C pin is tied to ground in the subcircuit (as on the real chip).

// PinModes: undef_mode=0, input, openCo, output, source

const int    N    = 2;
const double VTH  = 2.5171;   // end of pulse (RC rising)
const double VDIS = 0.05;     // capacitor discharged
const double KEXP = 0.496585; // exp(-K), K = 0.7
const bool   RETRIG = true;
const bool   CLR_ARMED = false;

array<IoPin@> aPin(N);
array<IoPin@> bPin(N);
array<IoPin@> clPin(N);
array<IoPin@> qPin(N);
array<IoPin@> nqPin(N);
array<IoPin@> dPin(N);     // gate of the discharge MOSFET (in the subcircuit, RDSon 1 Ohm, RC to ground)
array<IoPin@> rcPin(N);

array<int>  m_phase(N);    // 0 idle, 1 discharging, 2 charging
array<bool> m_lastT(N);
array<bool> m_lastClr(N);
array<bool> m_armed(N);
array<double> m_vth(N);    // end of pulse for this charge

void setup()
{
    for( int u=0; u<N; u++ )
    {
        @aPin[u]  = component.getPin("A"+u);
        @bPin[u]  = component.getPin("B"+u);
        @clPin[u] = component.getPin("L"+u);
        @qPin[u]  = component.getPin("Q"+u);
        @nqPin[u] = component.getPin("N"+u);
        @dPin[u]  = component.getPin("D"+u);
        @rcPin[u] = component.getPin("R"+u);
    }
}

bool trigger( int u )
{
    return aPin[u].getInpState() || !bPin[u].getInpState(); // A | !B: A rising (B high) or B falling (A low)
}

void reset()
{
    for( int u=0; u<N; u++ )
    {
        aPin[u].setPinMode( 1 ); aPin[u].changeCallBack( element, true );
        bPin[u].setPinMode( 1 ); bPin[u].changeCallBack( element, true );
        clPin[u].setPinMode( 1 ); clPin[u].changeCallBack( element, true );
        qPin[u].setPinMode( 3 );
        nqPin[u].setPinMode( 3 );
        dPin[u].setPinMode( 3 ); dPin[u].setOutState( false );   // Discharge off
        rcPin[u].setPinMode( 1 );                                // Capacitor voltage
        rcPin[u].changeCallBack( element, true );                // Watch the capacitor voltage

        m_phase[u]   = 0;
        m_lastT[u]   = trigger( u );
        m_lastClr[u] = clPin[u].getInpState();
        m_armed[u]   = !m_lastT[u];
        qPin[u].setOutState( false );
        nqPin[u].setOutState( true );
    }
}

void voltChanged()
{
    for( int u=0; u<N; u++ ) update( u );
}

void update( int u )
{
    bool clr = clPin[u].getInpState();
    bool t   = trigger( u );
    bool fire = false;

    if( !clr )                       // Clear: end the pulse
    {
        if( m_phase[u] != 0 ){ m_phase[u] = 0; dPin[u].setOutState( false ); }
    }
    else
    {
        if( !t ) m_armed[u] = true;
        bool tRise = t && !m_lastT[u];
        bool cRise = false;                  // reset release never triggers
        if( tRise || cRise ){ fire = true; m_armed[u] = false; }
    }
    if( fire && ( m_phase[u] == 0 || ( RETRIG && m_phase[u] == 2 ) ) )
    {
        m_phase[u] = 1;
        dPin[u].setOutState( true );     // Discharge the capacitor
    }
    double v = rcPin[u].getVoltage();
    if( m_phase[u] == 1 && v < VDIS )     // Discharged: charge
    {
        m_phase[u] = 2;
        m_vth[u] = -1;                      // set at the next reading: while the MOSFET is on, RC reads below the capacitor
        dPin[u].setOutState( false );
    }
    else if( m_phase[u] == 2 )
    {
        if( m_vth[u] < 0 ) m_vth[u] = 5 - (5 - v)*KEXP; // charging from v: reaching this takes K*R*C (VTH when v = 0)
        else if( v >= m_vth[u] ) m_phase[u] = 0;      // End of pulse
    }

    qPin[u].setOutState( m_phase[u] != 0 );
    nqPin[u].setOutState( m_phase[u] == 0 );
    m_lastT[u]   = t;
    m_lastClr[u] = clr;
}
