// 74582 4-bit BCD arithmetic logic unit (54F/74F582), scripted.
// !A/S low: add, F = A + B + C/!B (decimal). !A/S high: subtract by 9's complement addition,
// F = A + (9 - B) + C/!B: C/!B high gives A - B, low gives A - B - 1. C/!Bn+4: carry, or active-low borrow.
// A in 10..15 with B = 0 (add): binary to BCD conversion, F = A - 10 (+ carry in), carry out high.
// Digit sum s = A + B (or A + 9's complement of B):
//   !G (carry generate, for a 'F182 lookahead generator): low when s >= 10 (carry whatever the carry in)
//   !P (carry propagate): low when s >= 9 (a carry in passes through)
// A=B (open collector): off (high with a pull-up) in subtract mode when F = 0 (A equals B with C/!B high).

// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ PortA = component.getPort("PORTA");
IoPort@ PortB = component.getPort("PORTB");
IoPort@ PortF = component.getPort("PORTF");

IoPin@ ciPin = component.getPin("Ci");
IoPin@ asPin = component.getPin("AS");
IoPin@ coPin = component.getPin("Co");
IoPin@ abPin = component.getPin("AB");
IoPin@ pPin  = component.getPin("P");
IoPin@ gPin  = component.getPin("G");

void setup(){}

void reset()
{
    PortA.setPinMode( 1 ); // Input
    PortB.setPinMode( 1 );
    ciPin.setPinMode( 1 );
    asPin.setPinMode( 1 );

    PortF.setPinMode( 3 ); // Output
    coPin.setPinMode( 3 );
    abPin.setPinMode( 2 ); // Open collector, as the real chip
    pPin.setPinMode( 3 );
    gPin.setPinMode( 3 );

    PortA.changeCallBack( element, true ); // Register for input voltage changes
    PortB.changeCallBack( element, true );
    ciPin.changeCallBack( element, true );
    asPin.changeCallBack( element, true );

    voltChanged(); // Outputs valid from the start
}

void voltChanged()
{
    uint A  = PortA.getInpState() & 0x0F;
    uint B  = PortB.getInpState() & 0x0F;
    uint ci = ciPin.getInpState() ? 1 : 0;
    bool sub = asPin.getInpState();

    uint y = B;
    if( sub ) y = (9 - B) & 0x0F;   // 9's complement of B

    uint s = A + y;                  // Digit sum without carry in
    uint t = s + ci;
    bool carry = t >= 10;
    uint F = t & 0x0F;
    if( carry ) F = (t - 10) & 0x0F; // Decimal correction

    PortF.setOutState( F );
    coPin.setOutState( carry );      // Carry, or no borrow
    abPin.setOutState( sub && F == 0 );
    gPin.setOutState( s < 10 );      // !G
    pPin.setOutState( s < 9 );       // !P
}
