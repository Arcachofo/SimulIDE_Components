// 74504 (Am2504) 12-bit successive approximation register, scripted from the Am2502/3/4 datasheet.
// Clocked on the LOW-to-HIGH transition of CP.
// !S low at a clock rise: start, Q11 = L, all other outputs H, !CC = H.
// Then each clock rise enters D into the bit under test and sets the next lower bit L.
// When D goes into Q0, !CC goes L and the register holds until the next start.
// DO: serial data output, D delayed one clock.
// !E (active low enable, for expansion): high forces the Q11 output H at once and stops the conversion;
//   a start still resets the register. The datasheet does not say what !Q11 does then:
//   here it stays the complement of the Q11 pin.

// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ PortQ = component.getPort("PORTQ");

IoPin@ dPin  = component.getPin("D");
IoPin@ sPin  = component.getPin("S");
IoPin@ cpPin = component.getPin("CP");
IoPin@ nqPin = component.getPin("NQ");
IoPin@ ccPin = component.getPin("CC");
IoPin@ ePin  = component.getPin("E");
IoPin@ doPin = component.getPin("DO");

const uint FULL = 0xfff;
const uint MSB  = 0x800;

uint m_q;       // register bits
int  m_test;    // bit under test, -1: conversion complete
bool m_conv;    // conversion running (!CC high)
bool m_do;      // serial data output
bool m_lastCk;

void setup(){}

void reset()
{
    dPin.setPinMode( 1 ); // Input
    sPin.setPinMode( 1 );
    cpPin.setPinMode( 1 );
    ePin.setPinMode( 1 );

    PortQ.setPinMode( 3 ); // Output
    nqPin.setPinMode( 3 );
    ccPin.setPinMode( 3 );
    doPin.setPinMode( 3 );

    cpPin.changeCallBack( element, true ); // Register for input voltage changes
    ePin.changeCallBack( element, true );

    m_q    = FULL;  // Power up: conversion complete, all outputs high,
    m_test = -1;    // so a start (!S = !CC, continuous mode) begins at the first clock
    m_conv = false;
    m_do   = false;
    m_lastCk = cpPin.getInpState();
    update();
}

void voltChanged()
{
    bool ck = cpPin.getInpState();
    if( ck && !m_lastCk ) clockRise();
    m_lastCk = ck;
    update();
}

void clockRise()
{
    bool d = dPin.getInpState();
    m_do = d;

    if( !sPin.getInpState() ) // Start
    {
        m_q = FULL & ~MSB;
        m_test = 11;
        m_conv = true;
        return;
    }
    if( ePin.getInpState() ) return; // Disabled (expansion)
    if( m_test < 0 ) return;                // Conversion complete: hold

    uint bit = 1 << uint(m_test);
    if( d ) m_q |= bit;
    else    m_q &= ~bit;

    m_test--;
    if( m_test >= 0 ) m_q &= ~(1 << uint(m_test)); // Next bit to test
    else              m_conv = false;             // Data went into Q0
}

void update()
{
    uint q = m_q;
    if( ePin.getInpState() ) q |= MSB;
    PortQ.setOutState( q );
    nqPin.setOutState( (q & MSB) == 0 );
    ccPin.setOutState( m_conv );
    doPin.setOutState( m_do );
}
