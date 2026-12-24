// 74382 4-bit ALU / function generator, scripted.
// S2 S1 S0: 0 clear, 1 B minus A, 2 A minus B, 3 A plus B, 4 A xor B, 5 A or B, 6 A and B, 7 preset.
// Arithmetic: x + y + Ci with (x,y) = (!A,B), (A,!B), (A,B).
// Logic modes: F as above, carry chain fed with x = F, y = 0 (as the gate version).
// Co: carry out; OVR: two's complement overflow (carry into bit 3 xor carry out).
// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ PortA = component.getPort("PORTA");
IoPort@ PortB = component.getPort("PORTB");
IoPort@ PortS = component.getPort("PORTS");
IoPort@ PortF = component.getPort("PORTF");

IoPin@ ciPin = component.getPin("Ci");
IoPin@ o1Pin = component.getPin("Co");
IoPin@ o2Pin = component.getPin("OV");

void setup(){}

void reset()
{
    PortA.setPinMode( 1 ); // Input
    PortB.setPinMode( 1 );
    PortS.setPinMode( 1 );
    ciPin.setPinMode( 1 );

    PortF.setPinMode( 3 ); // Output
    o1Pin.setPinMode( 3 );
    o2Pin.setPinMode( 3 );

    PortA.changeCallBack( element, true ); // Register for input voltage changes
    PortB.changeCallBack( element, true );
    PortS.changeCallBack( element, true );
    ciPin.changeCallBack( element, true );

    voltChanged(); // Outputs valid from the start
}

void voltChanged()
{
    uint A  = PortA.getInpState() & 0x0F;
    uint B  = PortB.getInpState() & 0x0F;
    uint S  = PortS.getInpState() & 0x07;
    uint ci = ciPin.getInpState() ? 1 : 0;

    uint x = 0, y = 0, F = 0;
    switch( S ){
        case 1: x = ~A & 0x0F; y = B; break;
        case 2: x = A; y = ~B & 0x0F; break;
        case 3: x = A; y = B;         break;
        case 0: F = 0;      break;
        case 4: F = A ^ B;  break;
        case 5: F = A | B;  break;
        case 6: F = A & B;  break;
        case 7: F = 0x0F;   break;
    }
    if( S == 0 || S > 3 ){ x = F; y = 0; }

    uint t = x + y + ci;
    if( S >= 1 && S <= 3 ) F = t & 0x0F;

    PortF.setOutState( F );
    bool c4 = (t & 0x10) > 0;
    bool c3 = ( ((x & 7) + (y & 7) + ci) & 8 ) > 0;
    bool ovr = c4;                          // Logic modes: OVR follows Co (as the gate version)
    if( S >= 1 && S <= 3 ) ovr = c3 != c4;  // Arithmetic: overflow = carry into bit 3 xor carry out
    o1Pin.setOutState( c4 );  // Co
    o2Pin.setOutState( ovr ); // OVR
}
