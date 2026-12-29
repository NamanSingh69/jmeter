# usage: run.sh NAME ; needs a built JMeter in the checkout
cd "$GITHUB_WORKSPACE"
bin/jmeter-server -Djava.rmi.server.hostname=127.0.0.1 -Jserver.rmi.ssl.disable=true > server-$1.log 2>&1 &
sleep 15
for delay in 0 5 25; do
  sudo tc qdisc del dev lo root 2>/dev/null
  [ $delay = 0 ] || sudo tc qdisc add dev lo root netem delay ${delay}ms
  for mode in Asynch StrippedBatch; do for i in 1 2 3; do
    f=$1-$mode-$delay-$i.csv
    timeout 120 bin/jmeter -n -t probe/plan.jmx -R 127.0.0.1 -l $f -Jmode=$mode -Jserver.rmi.ssl.disable=true -Djava.rmi.server.hostname=127.0.0.1 -Jjmeter.save.saveservice.output_format=csv > out.log 2>&1 || { echo "exit $?"; tail -5 out.log; }
    echo "RESULT $1 mode=$mode delay=${delay}ms run=$i rows=$(( $(wc -l < $f) - 1 )) of 1000"
  done; done
done
sudo tc qdisc del dev lo root 2>/dev/null
tail -5 server-$1.log
pkill -f ApacheJMeter; sleep 3
