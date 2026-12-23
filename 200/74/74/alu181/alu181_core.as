// 74181 4-bit ALU, scripted.
// Works on pin levels with the active-high data function table (the chip is the same for active-low data:
// with active-low data the same pin levels follow the active-low table).
// Per bit:  U = A + B·S0 + !B·S1      V = A·!B·S2 + A·B·S3
// Arithmetic (M low): F = U plus V plus carry (carry in when Cn is low), Cn+4 low = carry out
// Logic (M high):     F = NOT( U xor V )
// !G, !P: TI logic diagram, n1 = NOT U, n2 = NOT V:
//   !P = NAND( n2_0..n2_3 ),  !G = NOR( n1_3, n2_3·n1_2, n2_3·n2_2·n1_1, n2_3·n2_2·n2_1·n1_0 )
// A=B: open collector, off (high with a pull-up) when F = 1111

// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ PortA = component.getPort("PORTA");
IoPort@ PortB = component.getPort("PORTB");
IoPort@ PortS = component.getPort("PORTS");
IoPort@ PortF = component.getPort("PORTF");

IoPin@  mPin  = component.getPin("M");
IoPin@  cnPin = component.getPin("Cn");
IoPin@  c4Pin = component.getPin("Cn4");
IoPin@  abPin = component.getPin("AB");
IoPin@  gPin  = component.getPin("G");
IoPin@  pPin  = component.getPin("P");

void setup(){}

void reset()
{
    PortA.setPinMode( 1 ); // Input
    PortB.setPinMode( 1 );
    PortS.setPinMode( 1 );
    mPin.setPinMode( 1 );
    cnPin.setPinMode( 1 );

    PortF.setPinMode( 3 ); // Output
    c4Pin.setPinMode( 3 );
    abPin.setPinMode( 2 ); // Open collector, as the real chip
    gPin.setPinMode( 3 );
    pPin.setPinMode( 3 );

    PortA.changeCallBack( element, true ); // Register for input voltage changes
    PortB.changeCallBack( element, true );
    PortS.changeCallBack( element, true );
    mPin.changeCallBack( element, true );
    cnPin.changeCallBack( element, true );

    voltChanged(); // Outputs valid from the start
}

void voltChanged()
{
    uint A = PortA.getInpState() & 0x0F;
    uint B = PortB.getInpState() & 0x0F;
    uint S = PortS.getInpState() & 0x0F;
    uint nB = ~B & 0x0F;

    uint U = A;                                // U = A + B·S0 + !B·S1
    if( (S & 1) > 0 ) U |= B;
    if( (S & 2) > 0 ) U |= nB;
    uint V = 0;                                // V = A·!B·S2 + A·B·S3
    if( (S & 4) > 0 ) V |= A & nB;
    if( (S & 8) > 0 ) V |= A & B;

    uint cin = cnPin.getInpState() ? 0 : 1;    // Carry in when Cn is low
    uint sum = U + V + cin;

    uint F;
    if( mPin.getInpState() ) F = ~(U ^ V) & 0x0F; // Logic
    else                     F = sum & 0x0F;      // Arithmetic

    uint n1 = ~U & 0x0F;
    uint n2 = ~V & 0x0F;
    bool g = ((n1>>3)&1) == 1
          || ( ((n2>>3)&1) == 1 && ((n1>>2)&1) == 1 )
          || ( ((n2>>3)&1) == 1 && ((n2>>2)&1) == 1 && ((n1>>1)&1) == 1 )
          || ( ((n2>>3)&1) == 1 && ((n2>>2)&1) == 1 && ((n2>>1)&1) == 1 && (n1&1) == 1 );

    PortF.setOutState( F );
    c4Pin.setOutState( (sum & 0x10) == 0 );    // Low = carry out
    abPin.setOutState( F == 0x0F );
    gPin.setOutState( !g );
    pPin.setOutState( n2 != 0x0F );
}
