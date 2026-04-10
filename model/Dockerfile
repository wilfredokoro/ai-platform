FROM nvcr.io/nvidia/tritonserver:23.10-py3

RUN pip install --upgrade awscli boto3 --quiet

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8000 8001 8002

ENTRYPOINT ["/entrypoint.sh"]
