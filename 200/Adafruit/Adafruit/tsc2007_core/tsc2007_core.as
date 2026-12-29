// TSC2007 4-wire resistive touch screen controller, I2C (TI SBAS405A).
// VREF = VDD/REF pin (ratiometric). Below 1.2 V (minimum supply) conversions read 0. Temperature fixed at 25 C.

IoPin@ sdaPin = component.getPin("SDA");
IoPin@ sclPin = component.getPin("SCL");
IoPin@ irqPin = component.getPin("IRQ");
IoPin@ auxPin = component.getPin("AUX");
IoPin@ vddPin = component.getPin("VDD");

IoPin@ ypPin = component.getPin("YP");
IoPin@ ynPin = component.getPin("YN");
IoPin@ xpPin = component.getPin("XP");
IoPin@ xnPin = component.getPin("XN");

IoPort@ addrPort = component.getPort("PORTA");

const double VDD_MIN = 1.2;
const double TEMP0_V = 0.580;          // TEMP1 diode at 25 C (datasheet: 580 mV, -2.1 mV/C)
const double TEMP1_V = 0.580+0.11588;  // TEMP2 diode: + 298.15 K / 2.573 mV/K
const uint64 SAMPLE_T = 5000000;       // 5 us: drivers settle, then the input is sampled
const uint64 CONV12_T = 100000000;     // 100 us: end of a 12-bit conversion, pen detect back (PD0 = 0)
const uint64 CONV8_T  =  50000000;     //  50 us: 8-bit

enum pinMode_t{ undef_mode=0, input, openCo, output, source };
enum twiMode_t{ TWI_OFF=0, TWI_MASTER, TWI_SLAVE };

uint8  m_address;
uint   m_func;        // C3-C0 of the last command
bool   m_pd0;         // PD0 of the last command: 1 = drivers stay on, pen detect off
bool   m_8bit;        // M of the last command
bool   m_8bitData;    // resolution of the data in m_data
uint   m_data;        // last conversion result
uint   m_byte;        // bytes sent in this read
uint   m_phase;       // 0 none, 1 sample pending, 2 end of conversion pending, 3 PENIRQ update
bool   m_penDetect;   // pen detect active: Y- to GND, X+ pulled up by RIRQ, PENIRQ follows X+
double m_rirq;        // 50k or 90k (setup command)
double m_vref;        // VDD/REF voltage

void setup()
{
    print("TSC2007 setup() OK");
}

void reset()
{
    sdaPin.setPinMode( openCo );
    sclPin.setPinMode( openCo );
    auxPin.setPinMode( input );
    vddPin.setPinMode( input );
    vddPin.changeCallBack( element, true );
    irqPin.setPinMode( output );

    addrPort.setPinMode( input );
    addrPort.changeCallBack( element, true );

    twi.setMode( TWI_SLAVE );

    m_func = 0; m_pd0 = false; m_8bit = false; m_8bitData = false;
    m_data = 0; m_byte = 0; m_phase = 0; m_rirq = 50000; m_vref = 0;
    readVref();

    setDrivers( 0 );
    setPenDetect( true );   // power-up: PD1 = PD0 = 0
    setAddress();
}

void setAddress()
{
    m_address = 0x48 | (addrPort.getInpState() & 3);
    twi.setAddress( m_address );
}

void readVref() // PENIRQ output high = VDD
{
    m_vref = vddPin.getVoltage();
    irqPin.setOutHighV( m_vref );
}

void voltChanged() // address pins, VDD or X+ (pen detect)
{
    setAddress();
    double v = vddPin.getVoltage();
    if( v-m_vref > 0.001 || m_vref-v > 0.001 )  // supply changed: drivers and pull-up follow it
    {
        readVref();
        if( m_penDetect ) xpPin.setVoltage( m_vref );
        else              setDrivers( m_drivers );
    }
    if( m_penDetect ) irqPin.setOutState( xpPin.getVoltage() > m_vref/2 );
}

// drivers: 0 off, 1 X (X+ VDD, X- GND), 2 Y (Y+ VDD, Y- GND), 3 Y+ VDD and X- GND
uint m_drivers = 0;
void setDrivers( uint d )
{
    m_drivers = d;
    drive( xpPin, d == 1, m_vref );
    drive( xnPin, d == 1 || d == 3, 0 );
    drive( ypPin, d == 2 || d == 3, m_vref );
    drive( ynPin, d == 2, 0 );
}

void drive( IoPin@ pin, bool on, double v )
{
    if( on ){
        pin.setPinMode( source );
        pin.setImpedance( 0.1 );   // switch resistance (after setPinMode: it resets the impedance)
        pin.setVoltage( v );
    }
    else pin.setPinMode( input );
}

void setPenDetect( bool on )
{
    m_penDetect = on;
    if( on ){
        setDrivers( 0 );
        ynPin.setPinMode( source );       // Y- driver to GND
        ynPin.setImpedance( 0.1 );
        ynPin.setVoltage( 0 );
        xpPin.setPinMode( source );       // X+ pulled up to VDD by RIRQ
        xpPin.setImpedance( m_rirq );
        xpPin.setVoltage( m_vref );
        xpPin.changeCallBack( element, true );
        m_phase = 3;                      // read X+ once the circuit has settled
        component.addEvent( 1000000 );
    }else{
        xpPin.changeCallBack( element, false );
        setDrivers( 0 );
        irqPin.setOutState( false );      // forced low while pen detect is off
    }
}

void setTwiState( int s )
{
    if( s == 0x60 )                       // own address + write: pen detect disabled
    {
        component.cancelEvents();
        m_phase = 0;
        setPenDetect( false );
        m_byte = 0;
    }
    else if( s == 0xC0 ) m_byte = 0;      // master NACK: end of a read
}

void byteReceived( uint d )
{
    uint func = (d >> 4) & 0xF;

    if( func == 0xB )                     // setup: D1 filter (not modelled), D0 RIRQ 90k
    {
        m_rirq = ((d & 1) != 0) ? 90000 : 50000;
        if( !m_pd0 ) setPenDetect( true );
        return;
    }
    if( func == 1 || func == 3 || (func >= 5 && func <= 7) ) // reserved
    {
        if( !m_pd0 ) setPenDetect( true );
        return;
    }
    m_func = func;
    m_pd0  = ((d >> 2) & 1) != 0;
    m_8bit = (d & 2) != 0;

    setPenDetect( false );
    switch( func )
    {
        case 0x8: setDrivers( 1 ); return;   // activate X drivers, no conversion
        case 0x9: setDrivers( 2 ); return;   // activate Y drivers
        case 0xA: setDrivers( 3 ); return;   // activate Y+, X- drivers
        case 0xC: setDrivers( 1 ); break;    // measure X (input Y+)
        case 0xD: setDrivers( 2 ); break;    // measure Y (input X+)
        case 0xE: setDrivers( 3 ); break;    // measure Z1 (input X+)
        case 0xF: setDrivers( 3 ); break;    // measure Z2 (input Y-)
        default:  setDrivers( 0 ); break;    // TEMP0, AUX, TEMP1
    }
    component.cancelEvents();
    m_phase = 1;
    component.addEvent( SAMPLE_T );
}

void runEvent()
{
    if( m_phase == 1 )                    // sample and convert
    {
        double v = 0;
        switch( m_func )
        {
            case 0x0: v = TEMP0_V; break;
            case 0x2: v = auxPin.getVoltage(); break;
            case 0x4: v = TEMP1_V; break;
            case 0xC: v = ypPin.getVoltage(); break;
            case 0xD: v = xpPin.getVoltage(); break;
            case 0xE: v = xpPin.getVoltage(); break;
            case 0xF: v = ynPin.getVoltage(); break;
        }
        double full = m_8bit ? 256 : 4096;
        double c = 0;
        if( m_vref >= VDD_MIN ) c = v/m_vref*full;
        if( c < 0 ) c = 0;
        if( c > full-1 ) c = full-1;
        m_data = uint( c );
        m_8bitData = m_8bit;
        m_byte = 0;

        m_phase = 2;
        uint64 t = m_8bit ? CONV8_T : CONV12_T;
        component.addEvent( t-SAMPLE_T );
    }
    else if( m_phase == 3 )               // pen detect just enabled
    {
        m_phase = 0;
        if( m_penDetect ) irqPin.setOutState( xpPin.getVoltage() > m_vref/2 );
    }
    else if( m_phase == 2 )               // end of conversion
    {
        m_phase = 0;
        if( !m_pd0 ) setPenDetect( true ); // power down between cycles, pen detect on
        else if( m_func < 0x8 ) setDrivers( 0 ); // TEMP/AUX: no drivers; X/Y/Z drivers stay on
    }
}

uint slaveWrite() // Master is reading: D11-D4, then D3-D0 0000 (12-bit); D7-D0 (8-bit)
{
    uint b = 0;
    if( m_8bitData ){
        if( m_byte == 0 ) b = m_data & 0xFF;
    }else{
        if     ( m_byte == 0 ) b = (m_data >> 4) & 0xFF;
        else if( m_byte == 1 ) b = (m_data & 0xF) << 4;
    }
    m_byte++;
    return b;
}
