cd "$GITHUB_WORKSPACE"
bin/jmeter-server -Djava.rmi.server.hostname=127.0.0.1 -Jserver.rmi.ssl.disable=true > server-$1.log 2>&1 &
sleep 15
for rate in none 1gbit 200mbit; do
  sudo tc qdisc del dev lo root 2>/dev/null
  [ $rate = none ] || sudo tc qdisc add dev lo root netem delay 1ms rate $rate limit 100000
  tc qdisc show dev lo
  for mode in Asynch StrippedAsynch Batch; do for i in 1 2 3; do
    f=$1-$mode-$rate-$i.csv
    timeout 180 bin/jmeter -n -t probe/plan.jmx -R 127.0.0.1 -l $f -Jmode=$mode -Jserver.rmi.ssl.disable=true -Djava.rmi.server.hostname=127.0.0.1 -Jjmeter.save.saveservice.output_format=csv > out.log 2>&1 || { echo "exit $?"; tail -5 out.log; }
    echo "RESULT $1 mode=$mode rate=$rate run=$i rows=$(( $(wc -l < $f) - 1 )) of 400 bytes=$(tail -1 $f | cut -d, -f10)"
  done; done
done
sudo tc qdisc del dev lo root 2>/dev/null
grep -hc "Using batch queue size" jmeter-server.log bin/jmeter-server.log 2>/dev/null
pkill -f ApacheJMeter; sleep 3; true
