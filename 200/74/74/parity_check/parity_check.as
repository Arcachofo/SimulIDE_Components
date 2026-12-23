
// PinModes: undef_mode=0, input, openCo, output, source

IoPort@ portI = component.getPort("PORTI");
IoPort@ portO = component.getPort("PORTO");

void setup()
{
}

void reset()
{
    portO.setPinMode( 3 );  // Output
    portI.changeCallBack( element, true );
    portO.setOutState( 2 );
}

void voltChanged()
{
    uint16 data = portI.getInpState();
    int odd = 0;
    for( int i=0; i<16; ++i )
    {
        odd ^= data & 1;
        data >>= 1;
    }
    portO.setOutState( 1+odd );
}
