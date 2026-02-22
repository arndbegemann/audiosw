#!/bin/bash

GPIO_PIN=27
GPIO_NAME="gpio${GPIO_PIN}"
OUT=false
NEXT_STATE=ST_OFF
STATE=$NEXT_STATE
STATE_BEFORE=INIT

TIMEOUT=0;
# TIMEOUT
OFF_TIMEOUT=300 # 5min
ON_TIMEOUT=10 # 10sec

trap cleanup SIGTERM SIGINT

#
# Set GPIP Out: In/OFF
#
set_pwr() {
  if $1 ; then
    echo "Switch $GPIO_NAME on!"
   pinctrl set $GPIO_PIN op dh
  else
    echo "Switch $GPIO_NAME off!"
    pinctrl set $GPIO_PIN op dl
  fi
}

#
# Cleanup Sigterm Function
#
cleanup()
{
  echo "Script End: Switch off Audio!"
  set_pwr false
  exit
}

#
# check if audio is running
#
is_running() {
  if grep -q RUNNING /proc/asound/card*/*p/*/status 2>&1; then
    return 0 
  fi
  return 1
}


#
# Endles Loop
#
while [ true ]; do
  STATE=$NEXT_STATE
  #echo "STATE: ${STATE}"
  case $STATE in
    ST_OFF_TIMEOUT)
      if [ $STATE != $STATE_BEFORE ]; then
        echo "STATE: ST_OFF_TIMEOUT"
        TIMEOUT=0
      fi
      if is_running; then
        #echo "Playing"
        NEXT_STATE=ST_ON;
      else
       #echo "Idle"
       TIMEOUT=$((TIMEOUT + 1))
       #echo "TIMEOUT: $TIMEOUT"
       if [ $TIMEOUT -ge $OFF_TIMEOUT ]; then
      	NEXT_STATE=ST_OFF;
       fi
      fi
      ;;
    ST_OFF)
      if [ $STATE != $STATE_BEFORE ]; then
        echo "STATE: ST_OFF"
        set_pwr false
      fi
      if is_running; then
        #echo "Playing"
        NEXT_STATE=ST_ON_TIMEOUT;
      fi
      ;;
    ST_ON_TIMEOUT)
      if [ $STATE != $STATE_BEFORE ]; then
        echo "STATE: ST_ON_TIMEOUT"
        TIMEOUT=0
      fi
      if is_running; then
        #echo "Playing"
          TIMEOUT=$((TIMEOUT + 1))
          if [ $TIMEOUT -ge $ON_TIMEOUT ]; then
      	    NEXT_STATE=ST_ON;
          fi
      else
       #echo "Idle"
       NEXT_STATE=ST_OFF;
      fi
      ;;
    ST_ON)
      if [ $STATE != $STATE_BEFORE ]; then
        echo "STATE: ST_ON"
        set_pwr true
      fi
      if ! is_running; then
        #echo "Idle"
        NEXT_STATE=ST_OFF_TIMEOUT;
      fi
      ;;
    *)
      NEXT_STATE=ST_OFF;
      ;;
  esac
  STATE_BEFORE=$STATE
  sleep 1 # Sleep 1 Second
done



