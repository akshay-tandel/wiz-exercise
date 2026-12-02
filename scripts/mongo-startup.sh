#!/bin/bash
set -e
exec > /var/log/mongo-startup.log 2>&1

if ! command -v mongod >/dev/null 2>&1; then
  apt-get update
  apt-get install -y gnupg curl
  curl -fsSL https://www.mongodb.org/static/pgp/server-4.4.asc | gpg --dearmor -o /usr/share/keyrings/mongodb-4.4.gpg
  echo "deb [arch=amd64 signed-by=/usr/share/keyrings/mongodb-4.4.gpg] https://repo.mongodb.org/apt/ubuntu focal/mongodb-org/4.4 multiverse" > /etc/apt/sources.list.d/mongodb-org-4.4.list
  apt-get update
  apt-get install -y mongodb-org=4.4.29 mongodb-org-server=4.4.29 mongodb-org-shell=4.4.29 mongodb-org-mongos=4.4.29 mongodb-org-tools=4.4.29
  apt-mark hold mongodb-org mongodb-org-server mongodb-org-shell mongodb-org-mongos mongodb-org-tools

  sed -i 's/bindIp: 127.0.0.1/bindIp: 0.0.0.0/' /etc/mongod.conf
  systemctl enable --now mongod
  until mongo --quiet --eval 'db.runCommand({ping:1})' >/dev/null 2>&1; do sleep 2; done

  mongo admin --eval "db.createUser({user:'appuser',pwd:'${db_pass}',roles:[{role:'readWrite',db:'go-mongodb'},{role:'dbAdmin',db:'go-mongodb'},{role:'backup',db:'admin'}]})"

  printf 'security:\n  authorization: enabled\n' >> /etc/mongod.conf
  systemctl restart mongod
fi

cat > /usr/local/bin/mongo-backup.sh <<'BACKUP'
#!/bin/bash
TS=$(date +%F-%H%M)
FILE=/tmp/mongo-$TS.gz
mongodump --username appuser --password '${db_pass}' --authenticationDatabase admin --db go-mongodb --archive=$FILE --gzip
gcloud storage cp $FILE gs://${bucket}/
rm -f $FILE
BACKUP
chmod +x /usr/local/bin/mongo-backup.sh

cat > /etc/cron.d/mongo-backup <<'CRON'
PATH=/usr/local/bin:/usr/bin:/bin:/snap/bin
0 2 * * * root /usr/local/bin/mongo-backup.sh >> /var/log/mongo-backup.log 2>&1
CRON
