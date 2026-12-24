// 74381 4-bit ALU / function generator, scripted.
// S2 S1 S0: 0 clear, 1 B minus A, 2 A minus B, 3 A plus B, 4 A xor B, 5 A or B, 6 A and B, 7 preset.
// Arithmetic: x + y + Ci with (x,y) = (!A,B), (A,!B), (A,B).
// Logic modes: F as above, carry chain fed with x = F, y = 0 (as the gate version).
// !G, !P: carry lookahead outputs of the x,y chain, propagate = x xor y.
// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ PortA = component.getPort("PORTA");
IoPort@ PortB = component.getPort("PORTB");
IoPort@ PortS = component.getPort("PORTS");
IoPort@ PortF = component.getPort("PORTF");

IoPin@ ciPin = component.getPin("Ci");
IoPin@ o1Pin = component.getPin("P");
IoPin@ o2Pin = component.getPin("G");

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
    uint g = x & y;
    uint p = x ^ y;
    bool G = (g & 8) > 0
          || ( (p & 8) > 0 && (g & 4) > 0 )
          || ( (p & 12) == 12 && (g & 2) > 0 )
          || ( (p & 14) == 14 && (g & 1) > 0 );
    o1Pin.setOutState( p != 0x0F ); // !P
    o2Pin.setOutState( !G );        // !G
}
